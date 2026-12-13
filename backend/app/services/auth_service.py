"""Opérations d'inscription et d'authentification des comptes."""

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.security import hash_password, verify_login_password
from app.models import StudentProfile, User, UserPreferences


class EmailAlreadyRegisteredError(Exception):
    """L'adresse normalisée est déjà associée à un compte."""


def normalize_email(email: str) -> str:
    return email.strip().casefold()


def register_user(
    db: Session,
    *,
    full_name: str,
    email: str,
    password: str,
) -> User:
    normalized_email = normalize_email(email)
    existing_user = db.scalar(
        select(User.id).where(User.email == normalized_email)
    )
    if existing_user is not None:
        raise EmailAlreadyRegisteredError

    user = User(
        email=normalized_email,
        hashed_password=hash_password(password),
        is_active=True,
    )
    db.add(user)
    try:
        db.flush()
        profile = StudentProfile(
            full_name=full_name.strip(),
            email=normalized_email,
            user_id=user.id,
        )
        db.add(profile)
        db.flush()
        preferences = UserPreferences(
            profile_id=profile.id,
            user_id=user.id,
            theme="system",
            notifications_enabled=True,
            language="fr",
        )
        db.add(preferences)
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise EmailAlreadyRegisteredError from exc
    db.refresh(user)
    return user


def authenticate_user(
    db: Session,
    *,
    email: str,
    password: str,
) -> User | None:
    user = db.scalar(
        select(User).where(User.email == normalize_email(email))
    )
    if not verify_login_password(
        password,
        user.hashed_password if user is not None else None,
    ):
        return None
    return user
