"""Opérations métier et accès aux données des évaluations."""

from collections.abc import Iterator
from contextlib import contextmanager

from sqlalchemy import select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.models import Assessment, Module, StudySession
from app.schemas.assessment import AssessmentCreate, AssessmentUpdate


def _session_title(assessment: Assessment) -> str:
    """Titre lisible de la séance créée automatiquement depuis une évaluation."""
    return f"Révision — {assessment.title}"


def _linked_session(db: Session, assessment_id: int) -> StudySession | None:
    """Retourne la séance de révision liée à une évaluation, si elle existe."""
    return db.scalar(
        select(StudySession).where(StudySession.assessment_id == assessment_id)
    )


class AssessmentModuleNotFoundError(Exception):
    """Le module auquel rattacher l'évaluation n'existe pas."""


class AssessmentDatabaseError(Exception):
    """Une opération sur les évaluations a échoué en base de données."""


@contextmanager
def _database_operation(db: Session) -> Iterator[None]:
    """Annule la transaction et traduit les erreurs SQLAlchemy."""
    try:
        yield
    except SQLAlchemyError as exc:
        db.rollback()
        raise AssessmentDatabaseError(
            "Échec d'une opération en base de données."
        ) from exc


def get_all_assessments(
    db: Session,
    user_id: int,
    module_id: int | None = None,
) -> list[Assessment]:
    """Retourne les évaluations par date décroissante, éventuellement filtrées."""
    statement = select(Assessment).where(Assessment.user_id == user_id)
    if module_id is not None:
        statement = statement.where(Assessment.module_id == module_id)
    statement = statement.order_by(
        Assessment.assessment_date.desc(),
        Assessment.id.desc(),
    )

    with _database_operation(db):
        return list(db.scalars(statement).all())


def get_assessment_by_id(
    db: Session,
    assessment_id: int,
    user_id: int,
) -> Assessment | None:
    """Retourne une évaluation ou None si elle n'existe pas."""
    with _database_operation(db):
        return db.scalar(
            select(Assessment).where(
                Assessment.id == assessment_id,
                Assessment.user_id == user_id,
            )
        )


def create_assessment(
    db: Session,
    assessment_data: AssessmentCreate,
    user_id: int,
) -> Assessment:
    """Crée une évaluation rattachée à un module existant."""
    with _database_operation(db):
        module = db.scalar(
            select(Module).where(
                Module.id == assessment_data.module_id,
                Module.user_id == user_id,
            )
        )
        if module is None:
            raise AssessmentModuleNotFoundError(
                f"Le module {assessment_data.module_id} est introuvable."
            )

        assessment = Assessment(
            **assessment_data.model_dump(),
            user_id=user_id,
        )
        db.add(assessment)
        db.flush()
        if assessment.study_duration > 0:
            db.add(
                StudySession(
                    module_id=assessment.module_id,
                    user_id=user_id,
                    title=_session_title(assessment),
                    assessment_id=assessment.id,
                    session_date=assessment.assessment_date,
                    duration_minutes=assessment.study_duration,
                )
            )
        db.commit()
        db.refresh(assessment)
        return assessment


def update_assessment(
    db: Session,
    assessment_id: int,
    assessment_data: AssessmentUpdate,
    user_id: int,
) -> Assessment | None:
    """Applique les champs fournis et retourne None si absente."""
    changes = assessment_data.model_dump(exclude_unset=True)

    with _database_operation(db):
        assessment = db.scalar(
            select(Assessment).where(
                Assessment.id == assessment_id,
                Assessment.user_id == user_id,
            )
        )
        if assessment is None:
            return None

        title_changed = "title" in changes and changes["title"] != assessment.title
        for field, value in changes.items():
            setattr(assessment, field, value)

        if changes:
            db.flush()
            session = _linked_session(db, assessment.id)
            if session is not None:
                if assessment.study_duration > 0:
                    if title_changed:
                        session.title = _session_title(assessment)
                    session.session_date = assessment.assessment_date
                    session.duration_minutes = assessment.study_duration
                else:
                    db.delete(session)
            elif assessment.study_duration > 0:
                db.add(
                    StudySession(
                        module_id=assessment.module_id,
                        user_id=user_id,
                        title=_session_title(assessment),
                        assessment_id=assessment.id,
                        session_date=assessment.assessment_date,
                        duration_minutes=assessment.study_duration,
                    )
                )
            db.commit()
            db.refresh(assessment)
        return assessment


def delete_assessment(
    db: Session,
    assessment_id: int,
    user_id: int,
) -> Assessment | None:
    """Supprime une évaluation ou retourne None si elle n'existe pas."""
    with _database_operation(db):
        assessment = db.scalar(
            select(Assessment).where(
                Assessment.id == assessment_id,
                Assessment.user_id == user_id,
            )
        )
        if assessment is None:
            return None

        session = _linked_session(db, assessment.id)
        if session is not None:
            db.delete(session)
            db.flush()
        db.delete(assessment)
        db.commit()
        return assessment
