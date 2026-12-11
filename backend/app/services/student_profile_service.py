"""Opérations métier et accès aux données du profil étudiant."""

from collections.abc import Iterator
from contextlib import contextmanager

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import Session

from app.models import StudentProfile
from app.schemas.student_profile import StudentProfileCreate, StudentProfileUpdate

class StudentProfileAlreadyExistsError(Exception):
    """Un profil étudiant existe déjà pour cette application."""


class StudentProfileDatabaseError(Exception):
    """Une opération sur le profil a échoué en base de données."""


@contextmanager
def _database_operation(db: Session) -> Iterator[None]:
    """Annule la transaction et traduit les erreurs SQLAlchemy."""
    try:
        yield
    except SQLAlchemyError as exc:
        db.rollback()
        raise StudentProfileDatabaseError(
            "Échec d'une opération en base de données."
        ) from exc


def get_student_profile(db: Session, user_id: int) -> StudentProfile | None:
    """Retourne le profil de cet utilisateur ou None s'il n'existe pas."""
    with _database_operation(db):
        return db.scalar(
            select(StudentProfile).where(StudentProfile.user_id == user_id)
        )


def create_student_profile(
    db: Session,
    profile_data: StudentProfileCreate,
    user_id: int,
) -> StudentProfile:
    """Crée le profil de l'utilisateur et refuse les doublons."""
    with _database_operation(db):
        if db.scalar(
            select(StudentProfile.id).where(StudentProfile.user_id == user_id)
        ) is not None:
            raise StudentProfileAlreadyExistsError(
                "Un profil étudiant existe déjà pour ce compte."
            )

        profile = StudentProfile(**profile_data.model_dump(), user_id=user_id)
        db.add(profile)
        try:
            db.commit()
        except IntegrityError as exc:
            db.rollback()
            if (
                "student_profile.user_id" in str(exc.orig)
                or "uq_student_profile_user_id" in str(exc.orig)
            ):
                raise StudentProfileAlreadyExistsError(
                    "Un profil étudiant existe déjà pour ce compte."
                ) from exc
            raise StudentProfileDatabaseError(
                "Échec d'une contrainte en base de données."
            ) from exc
        db.refresh(profile)
        return profile


def update_student_profile(
    db: Session,
    profile_data: StudentProfileUpdate,
    user_id: int,
) -> StudentProfile | None:
    """Modifie les champs transmis ou retourne None si le profil est absent."""
    changes = profile_data.model_dump(exclude_unset=True)

    with _database_operation(db):
        profile = db.scalar(
            select(StudentProfile).where(StudentProfile.user_id == user_id)
        )
        if profile is None:
            return None

        for field, value in changes.items():
            setattr(profile, field, value)

        if changes:
            db.commit()
            db.refresh(profile)
        return profile
