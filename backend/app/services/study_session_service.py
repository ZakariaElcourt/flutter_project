"""Opérations métier et accès aux données des séances de révision."""

from collections.abc import Iterator
from contextlib import contextmanager

from sqlalchemy import select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.models import Assessment, Module, StudySession
from app.schemas.study_session import StudySessionCreate, StudySessionUpdate


class StudySessionModuleNotFoundError(Exception):
    """Le module auquel rattacher la séance n'existe pas."""


class LinkedStudySessionFieldsError(Exception):
    """Le module et la date d'une s?ance li?e proviennent de son ?valuation."""


class StudySessionDatabaseError(Exception):
    """Une opération sur les séances a échoué en base de données."""


@contextmanager
def _database_operation(db: Session) -> Iterator[None]:
    """Annule la transaction et traduit les erreurs SQLAlchemy."""
    try:
        yield
    except SQLAlchemyError as exc:
        db.rollback()
        raise StudySessionDatabaseError(
            "Échec d'une opération en base de données."
        ) from exc


def get_all_study_sessions(
    db: Session,
    user_id: int,
    module_id: int | None = None,
) -> list[StudySession]:
    """Retourne les séances par date décroissante, éventuellement filtrées."""
    statement = select(StudySession).where(StudySession.user_id == user_id)
    if module_id is not None:
        statement = statement.where(StudySession.module_id == module_id)
    statement = statement.order_by(
        StudySession.session_date.desc(),
        StudySession.id.desc(),
    )

    with _database_operation(db):
        return list(db.scalars(statement).all())


def get_study_session_by_id(
    db: Session,
    session_id: int,
    user_id: int,
) -> StudySession | None:
    """Retourne une séance ou None si elle n'existe pas."""
    with _database_operation(db):
        return db.scalar(
            select(StudySession).where(
                StudySession.id == session_id,
                StudySession.user_id == user_id,
            )
        )


def create_study_session(
    db: Session,
    session_data: StudySessionCreate,
    user_id: int,
) -> StudySession:
    """Crée une séance rattachée à un module existant."""
    with _database_operation(db):
        module = db.scalar(
            select(Module).where(
                Module.id == session_data.module_id,
                Module.user_id == user_id,
            )
        )
        if module is None:
            raise StudySessionModuleNotFoundError(
                f"Le module {session_data.module_id} est introuvable."
            )

        study_session = StudySession(
            **session_data.model_dump(),
            user_id=user_id,
        )
        db.add(study_session)
        db.commit()
        db.refresh(study_session)
        return study_session


def update_study_session(
    db: Session,
    session_id: int,
    session_data: StudySessionUpdate,
    user_id: int,
) -> StudySession | None:
    """Applique les champs fournis ou retourne None si la séance est absente."""
    changes = session_data.model_dump(exclude_unset=True)

    with _database_operation(db):
        study_session = db.scalar(
            select(StudySession).where(
                StudySession.id == session_id,
                StudySession.user_id == user_id,
            )
        )
        if study_session is None:
            return None

        if study_session.assessment_id is not None and any(
            field in changes and changes[field] != getattr(study_session, field)
            for field in ("module_id", "session_date")
        ):
            raise LinkedStudySessionFieldsError(
                "Modifiez le module ou la date depuis l’évaluation liée."
            )

        new_module_id = changes.get("module_id")
        if new_module_id is not None:
            module = db.scalar(
                select(Module).where(
                    Module.id == new_module_id,
                    Module.user_id == user_id,
                )
            )
            if module is None:
                raise StudySessionModuleNotFoundError(
                    f"Le module {new_module_id} est introuvable."
                )

        for field, value in changes.items():
            setattr(study_session, field, value)

        if study_session.assessment_id is not None:
            assessment = db.get(Assessment, study_session.assessment_id)
            if assessment is not None and "duration_minutes" in changes:
                assessment.study_duration = study_session.duration_minutes

        if changes:
            db.commit()
            db.refresh(study_session)
        return study_session


def delete_study_session(
    db: Session,
    session_id: int,
    user_id: int,
) -> StudySession | None:
    """Supprime une séance ou retourne None si elle n'existe pas."""
    with _database_operation(db):
        study_session = db.scalar(
            select(StudySession).where(
                StudySession.id == session_id,
                StudySession.user_id == user_id,
            )
        )
        if study_session is None:
            return None

        if study_session.assessment_id is not None:
            assessment = db.get(Assessment, study_session.assessment_id)
            if assessment is not None:
                assessment.study_duration = 0

        db.delete(study_session)
        db.commit()
        return study_session
