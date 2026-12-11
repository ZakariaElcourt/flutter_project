"""Tests d'inscription avec création de profil et isolation multi-utilisateur."""

from pathlib import Path
import pytest
from pydantic import ValidationError
from sqlalchemy import URL, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database.base import Base
from app.models import StudentProfile
from app.schemas.auth import RegistrationRequest
from app.services.auth_service import register_user
from app.services.student_profile_service import get_student_profile
from app.services.user_preferences_service import (
    get_user_preferences,
    update_user_preferences,
)
from app.schemas.user_preferences import UserPreferencesUpdate


@pytest.fixture
def db(tmp_path: Path):
    test_db = tmp_path / "auth_reg_test.db"
    engine = create_engine(
        URL.create("sqlite", database=str(test_db)),
        connect_args={"check_same_thread": False},
    )
    Base.metadata.create_all(bind=engine)
    session_factory = sessionmaker(bind=engine, autoflush=False, autocommit=False)
    session = session_factory()
    try:
        yield session
    finally:
        session.rollback()
        session.close()
        engine.dispose()


def test_registration_schema_rejects_invalid_email_and_short_password() -> None:
    with pytest.raises(ValidationError):
        RegistrationRequest(
            full_name="Zakaria",
            email="not-an-email",
            password="password1234",
        )

    with pytest.raises(ValidationError):
        RegistrationRequest(
            full_name="Zakaria",
            email="zak@gmail.com",
            password="short",
        )


def test_register_user_creates_isolated_profile_and_preserves_legacy(
    db: Session,
) -> None:
    legacy = StudentProfile(
        full_name="Ancien Profil",
        email="legacy@example.com",
        user_id=None,
    )
    db.add(legacy)
    db.commit()

    user_a = register_user(
        db,
        full_name="Compte A",
        email="a@gmail.com",
        password="password123456",
    )
    user_b = register_user(
        db,
        full_name="Compte B",
        email="b@gmail.com",
        password="password123456",
    )

    profile_a = get_student_profile(db, user_a.id)
    profile_b = get_student_profile(db, user_b.id)

    assert profile_a is not None
    assert profile_a.full_name == "Compte A"
    assert profile_a.email == "a@gmail.com"
    assert profile_a.user_id == user_a.id

    assert profile_b is not None
    assert profile_b.full_name == "Compte B"
    assert profile_b.email == "b@gmail.com"
    assert profile_b.user_id == user_b.id
    assert profile_a.id != profile_b.id

    db.refresh(legacy)
    assert legacy.user_id is None

    prefs_a = get_user_preferences(db, user_a.id)
    prefs_b = get_user_preferences(db, user_b.id)
    assert prefs_a is not None
    assert prefs_a.theme == "system"
    assert prefs_a.language == "fr"
    assert prefs_a.user_id == user_a.id

    assert prefs_b is not None
    assert prefs_b.theme == "system"
    assert prefs_b.language == "fr"
    assert prefs_b.user_id == user_b.id

    updated_a = update_user_preferences(
        db, UserPreferencesUpdate(theme="dark", language="en"), user_a.id
    )
    assert updated_a is not None
    assert updated_a.theme == "dark"
    assert updated_a.language == "en"
    assert get_user_preferences(db, user_b.id).theme == "system"
    assert get_user_preferences(db, user_b.id).language == "fr"
