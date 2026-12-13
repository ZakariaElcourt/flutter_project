"""Opérations métier et accès aux préférences utilisateur."""

from collections.abc import Iterator
from contextlib import contextmanager

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import Session

from app.models import StudentProfile, UserPreferences
from app.schemas.user_preferences import (
    UserPreferencesCreate,
    UserPreferencesUpdate,
)


class PreferencesProfileNotFoundError(Exception):
    """Le profil auquel rattacher les préférences n'existe pas."""


class PreferencesAlreadyExistsError(Exception):
    """Le profil possède déjà un enregistrement de préférences."""


class PreferencesDatabaseError(Exception):
    """Une opération sur les préférences a échoué en base de données."""


@contextmanager
def _database_operation(db: Session) -> Iterator[None]:
    """Annule la transaction et traduit les erreurs SQLAlchemy."""
    try:
        yield
    except SQLAlchemyError as exc:
        db.rollback()
        raise PreferencesDatabaseError(
            "Échec d'une opération en base de données."
        ) from exc


def get_user_preferences(db: Session, user_id: int) -> UserPreferences | None:
    """Retourne les préférences de l'utilisateur ou None."""
    with _database_operation(db):
        return db.scalar(
            select(UserPreferences).where(UserPreferences.user_id == user_id)
        )


def create_user_preferences(
    db: Session,
    preferences_data: UserPreferencesCreate,
    user_id: int,
) -> UserPreferences:
    """Crée les préférences si le profil existe et n'en possède pas déjà."""
    with _database_operation(db):
        profile = db.scalar(
            select(StudentProfile).where(
                StudentProfile.id == preferences_data.profile_id,
                StudentProfile.user_id == user_id,
            )
        )
        if profile is None:
            raise PreferencesProfileNotFoundError(
                f"Le profil {preferences_data.profile_id} est introuvable."
            )

        existing_preferences = db.scalar(
            select(UserPreferences.id).where(
                UserPreferences.user_id == user_id
            )
        )
        if existing_preferences is not None:
            raise PreferencesAlreadyExistsError(
                "Ce profil possède déjà des préférences."
            )

        preferences = UserPreferences(
            **preferences_data.model_dump(),
            user_id=user_id,
        )
        db.add(preferences)
        try:
            db.commit()
        except IntegrityError as exc:
            db.rollback()
            if (
                "user_preferences.profile_id" in str(exc.orig)
                or "user_preferences.user_id" in str(exc.orig)
            ):
                raise PreferencesAlreadyExistsError(
                    "Ce compte possède déjà des préférences."
                ) from exc
            raise PreferencesDatabaseError(
                "Échec d'une contrainte en base de données."
            ) from exc
        db.refresh(preferences)
        return preferences


def update_user_preferences(
    db: Session,
    preferences_data: UserPreferencesUpdate,
    user_id: int,
) -> UserPreferences | None:
    """Met à jour les préférences existantes ou retourne None."""
    changes = preferences_data.model_dump(exclude_unset=True)

    with _database_operation(db):
        preferences = db.scalar(
            select(UserPreferences).where(UserPreferences.user_id == user_id)
        )
        if preferences is None:
            return None

        for field, value in changes.items():
            setattr(preferences, field, value)

        if changes:
            db.commit()
            db.refresh(preferences)
        return preferences
