"""Private study workspace."""
import os
from datetime import date, timedelta
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, HTTPException, Query, UploadFile
from pydantic import BaseModel, Field, StringConstraints
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from app.models.revision import FocusReceipt

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import Assessment, Attempt, Deck, Exam, Module, Semester, StudySession, User
from app.services.chat_documents import LIMIT, safe_filename
from app.services.chat_provider import ChatUnavailable, complete
from app.services.revision import make_cards, overview, semantic_cards

router = APIRouter(prefix="/revision", tags=["Révisions"])
Account = Annotated[User, Depends(get_current_user)]
DB = Annotated[Session, Depends(get_db)]
Title = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]
Blocks = Annotated[int, Query(ge=1, le=8)]
Language = Literal["fr", "en", "ar"]


class Period(BaseModel):
    title: Title
    start: date
    end: date


class Deadline(BaseModel):
    title: Title
    semester_id: int
    module_id: int
    day: date


class Answers(BaseModel):
    mode: Literal["quiz", "exam"]
    answers: list[str] = Field(min_length=1, max_length=40)
    day: date


class CompletedFocus(BaseModel):
    module_id: int
    day: date
    minutes: int = Field(default=25, ge=1, le=120)
    end_ms: int = Field(gt=0, le=253402300799999)


@router.post("/focus")
def sync_focus(payload: CompletedFocus, db: DB, user: Account):
    owned(db, user, Module, payload.module_id)
    key = (user.id, payload.end_ms)
    db.add(FocusReceipt(user_id=user.id, end_ms=payload.end_ms))
    db.add(StudySession(user_id=user.id, module_id=payload.module_id,
                        title="Pomodoro", session_date=payload.day, duration_minutes=payload.minutes))
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        if db.get(FocusReceipt, key) is None:
            raise
    return {"recorded": True}


def owned(db, user, model, key):
    row = db.query(model).filter_by(id=key, user_id=user.id).first()
    if not row:
        raise HTTPException(404, "Élément introuvable.")
    return row


def save(db, row):
    db.add(row)
    db.commit()
    return {"id": row.id}


@router.post("/semesters")
def semester(payload: Period, db: DB, user: Account):
    if payload.end < payload.start:
        raise HTTPException(422, "La fin doit suivre le début.")
    return save(db, Semester(user_id=user.id, **payload.model_dump()))


@router.put("/semesters/{key}")
def update_semester(key: int, payload: Period, db: DB, user: Account):
    row = owned(db, user, Semester, key)
    if payload.end < payload.start:
        raise HTTPException(422, "Période incorrecte.")
    if db.query(Exam).filter(Exam.semester_id == key,
                             ~Exam.day.between(payload.start, payload.end)).first():
        raise HTTPException(409, "Des examens sont en dehors de la nouvelle période.")
    row.title, row.start, row.end = payload.title, payload.start, payload.end
    return save(db, row)


def validate_exam(payload: Deadline, db: DB, user: Account):
    term = owned(db, user, Semester, payload.semester_id)
    owned(db, user, Module, payload.module_id)
    if not term.start <= payload.day <= term.end:
        raise HTTPException(422, "La date doit appartenir au semestre.")


@router.post("/exams")
def exam(payload: Deadline, db: DB, user: Account):
    validate_exam(payload, db, user)
    return save(db, Exam(user_id=user.id, **payload.model_dump()))


@router.put("/exams/{key}")
def update_exam(key: int, payload: Deadline, db: DB, user: Account):
    row = owned(db, user, Exam, key)
    validate_exam(payload, db, user)
    row.title, row.day = payload.title, payload.day
    row.semester_id, row.module_id = payload.semester_id, payload.module_id
    return save(db, row)


@router.delete("/{kind}/{key}")
def remove(kind: Literal["semesters", "exams", "decks"], key: int, db: DB, user: Account):
    model = {"semesters": Semester, "exams": Exam, "decks": Deck}[kind]
    row = owned(db, user, model, key)
    if kind == "semesters" and db.query(Exam).filter_by(semester_id=key).first():
        raise HTTPException(409, "Supprime d’abord les examens de ce semestre.")
    db.delete(row)
    db.commit()
    return {"deleted": key}


@router.post("/decks")
def upload(module_id: int, file: UploadFile, db: DB, user: Account,
           semantic: bool = False, language: Language = "fr"):
    owned(db, user, Module, module_id)
    name = safe_filename(file.filename or "")
    if not name.lower().endswith(".pdf"):
        raise HTTPException(422, "Sélectionne un PDF.")
    try:
        raw = file.file.read(LIMIT + 1)
        if semantic:
            if os.getenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "0") != "1":
                raise HTTPException(403, "Envoi de documents désactivé sur le serveur.")
            cards = semantic_cards(raw, name, language)
        else:
            cards = make_cards(raw, name)
    except ChatUnavailable as error:
        raise HTTPException(error.status, str(error)) from error
    except ValueError as error:
        raise HTTPException(422, str(error)) from error
    return save(db, Deck(user_id=user.id, title=name, cards=cards, module_id=module_id))


@router.get("/decks/{key}")
def practice(key: int, db: DB, user: Account):
    return owned(db, user, Deck, key).cards


class Review(BaseModel):
    index: int = Field(ge=0)
    remembered: bool
    day: date = Field(le=date(9999, 10, 1))


def schedule(card, day, remembered):
    # A repeated submission on the same day must not double the interval.
    if card.get("reviewed", "") >= day.isoformat():
        return card
    interval = min(60, max(2, card.get("interval", 0) * 2)) if remembered else 1
    return {**card, "interval": interval, "reviewed": day.isoformat(),
            "due": (day + timedelta(days=interval)).isoformat()}


@router.post("/decks/{key}/review")
def review(key: int, payload: Review, db: DB, user: Account):
    deck = owned(db, user, Deck, key)
    if payload.index >= len(deck.cards):
        raise HTTPException(404)
    cards = list(deck.cards)
    cards[payload.index] = schedule(cards[payload.index], payload.day, payload.remembered)
    deck.cards = cards
    db.commit()
    return {"due": cards[payload.index]["due"]}


@router.post("/decks/{key}/attempts")
def grade(key: int, payload: Answers, db: DB, user: Account):
    deck = owned(db, user, Deck, key)
    cards = deck.cards[:10] if payload.mode == "quiz" else deck.cards
    if len(payload.answers) != len(cards):
        raise HTTPException(422, "Nombre de réponses incorrect.")
    correct = sum(c["answer"] == a for c, a in zip(cards, payload.answers))
    row = Attempt(user_id=user.id, deck_id=key, day=payload.day,
                  mode=payload.mode, correct=correct, total=len(cards))
    save(db, row)
    return {"correct": correct, "total": len(cards)}


@router.get("")
def workspace(today: date, db: DB, user: Account, blocks: Blocks = 2, minutes: int = Query(25, ge=1, le=120)):
    def mine(model):
        return db.query(model).filter_by(user_id=user.id)

    modules = {m.id: m for m in mine(Module)}
    exams = mine(Exam).order_by(Exam.day, Exam.id).all()
    decks = {d.id: d for d in mine(Deck).order_by(Deck.id.desc())}
    attempts = mine(Attempt).order_by(Attempt.id.desc()).all()
    stats = overview(today, blocks, modules, exams, mine(Assessment), mine(StudySession),
                     attempts, decks, minutes)
    return dict(**stats, owner=user.id, remote_documents=os.getenv("CHAT_ALLOW_REMOTE_DOCUMENTS","0") == "1",
                modules=[dict(id=m.id, name=m.name) for m in modules.values()],
                semesters=mine(Semester).order_by(Semester.start.desc()).all(),
                exams=exams,
                decks=[dict(id=d.id, title=d.title, module_id=d.module_id, count=len(d.cards))
                       for d in decks.values()],
                history=[dict(title=decks[a.deck_id].title, mode=a.mode, day=a.day,
                              correct=a.correct, total=a.total) for a in attempts[:10]])


@router.post("/coach")
def coach(today: date, db: DB, user: Account, blocks: Blocks = 2, language: Language = "fr", minutes: int = Query(25, ge=1, le=120)):
    data = workspace(today, db, user, blocks, minutes)
    # Explicit opt-in from the app. Never send names, titles or document content.
    summary = {k: data[k] for k in ("current", "previous", "accuracy", "attempts")}
    summary["lowest_grade"] = min(data["averages"].values(), default=None)
    summary["days_to_exam"] = min(((e.day - today).days for e in data["exams"]
                                   if e.day >= today), default=None)
    try:
        message = complete(
            f"Coach pédagogique. Réponds exclusivement en {language}. Propose deux actions réalisables aujourd’hui "
            "en 80 mots maximum. current et previous sont les minutes sur les 7 derniers "
            "jours et les 7 précédents, accuracy un pourcentage, lowest_grade une moyenne "
            "sur 20. Ignore les valeurs absentes. N'invente aucun chiffre.", str(summary), [])
    except ChatUnavailable as error:
        raise HTTPException(error.status, str(error)) from error
    return {"message": message}
