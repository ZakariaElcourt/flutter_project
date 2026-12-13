"""Tests de la base SQLAlchemy et des modèles, sans données persistantes."""

import unittest
from datetime import date

from sqlalchemy import URL, create_engine, inspect, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database.base import Base
from app.database.init_db import init_db
from app.models import (
    Assessment,
    Module,
    StudentProfile,
    StudySession,
    UserPreferences,
)


def test_database_initialization_uses_an_isolated_database(tmp_path) -> None:
    database_path = tmp_path / "initialization_test.db"
    test_engine = create_engine(
        URL.create("sqlite", database=str(database_path)),
    )
    try:
        init_db(test_engine)

        assert database_path.is_file()
        table_names = set(inspect(test_engine).get_table_names())
        assert {
            "modules",
            "assessments",
            "student_profile",
            "study_sessions",
            "user_preferences",
            "users",
            "alembic_version",
        } <= table_names
    finally:
        test_engine.dispose()


def test_sqlite_foreign_keys_are_enabled_for_engine_connections() -> None:
    test_engine = create_engine("sqlite:///:memory:")
    try:
        with test_engine.connect() as connection:
            assert connection.exec_driver_sql("PRAGMA foreign_keys").scalar_one() == 1
    finally:
        test_engine.dispose()


class ModelTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.engine = create_engine(
            "sqlite:///:memory:",
            connect_args={"check_same_thread": False},
        )
        Base.metadata.create_all(bind=cls.engine)

    @classmethod
    def tearDownClass(cls) -> None:
        cls.engine.dispose()

    def setUp(self) -> None:
        self.session = Session(self.engine)

    def tearDown(self) -> None:
        self.session.rollback()
        self.session.close()
        Base.metadata.drop_all(bind=self.engine)
        Base.metadata.create_all(bind=self.engine)

    def _module(self, **overrides: object) -> Module:
        values: dict[str, object] = {
            "name": "Module de test",
            "code": "TEST-001",
            "coefficient": 2.0,
        }
        values.update(overrides)
        return Module(**values)

    def _assessment(self, module: Module, **overrides: object) -> Assessment:
        values: dict[str, object] = {
            "title": "Évaluation de test",
            "score": 15.0,
            "assessment_date": date(2026, 1, 15),
            "study_duration": 60,
        }
        values.update(overrides)
        return Assessment(module=module, **values)

    def test_module_assessment_relationship_and_cascade_delete(self) -> None:
        module = self._module()
        assessment = self._assessment(module)
        self.session.add(module)
        self.session.commit()

        self.assertEqual(module.assessments, [assessment])
        self.assertIs(assessment.module, module)

        self.session.delete(module)
        self.session.commit()
        self.assertEqual(
            self.session.scalars(select(Assessment)).all(),
            [],
        )

    def test_unique_module_code_is_enforced_per_user(self) -> None:
        from app.models import User

        user1 = User(email="u1@example.com", hashed_password="x" * 60, is_active=True)
        user2 = User(email="u2@example.com", hashed_password="x" * 60, is_active=True)
        self.session.add_all([user1, user2])
        self.session.flush()

        # Deux utilisateurs différents peuvent utiliser le même code
        self.session.add_all(
            [
                Module(name="Mod U1", code="SHARED", coefficient=1.0, user_id=user1.id),
                Module(name="Mod U2", code="SHARED", coefficient=1.0, user_id=user2.id),
            ]
        )
        self.session.commit()

        # Deux modules du même utilisateur avec le même code sont refusés
        self.session.add(
            Module(name="Doublon U1", code="SHARED", coefficient=1.0, user_id=user1.id)
        )
        with self.assertRaises(IntegrityError):
            self.session.commit()

    def test_coefficient_must_be_positive(self) -> None:
        self.session.add(self._module(coefficient=0))

        with self.assertRaises(IntegrityError):
            self.session.commit()

    def test_assessment_score_must_be_between_zero_and_twenty(self) -> None:
        for score in (-0.1, 20.1):
            with self.subTest(score=score):
                module = self._module(code=f"SCORE-{score}")
                self.session.add(self._assessment(module, score=score))
                with self.assertRaises(IntegrityError):
                    self.session.commit()
                self.session.rollback()

    def test_assessment_score_boundaries_and_zero_duration_are_allowed(self) -> None:
        module = self._module()
        self.session.add_all(
            [
                self._assessment(
                    module,
                    title="Note minimale",
                    score=0,
                    study_duration=0,
                ),
                self._assessment(
                    module,
                    title="Note maximale",
                    score=20,
                    study_duration=0,
                ),
            ]
        )
        self.session.commit()

        self.assertEqual(len(module.assessments), 2)

    def test_study_duration_must_be_nonnegative(self) -> None:
        module = self._module()
        self.session.add(self._assessment(module, study_duration=-1))

        with self.assertRaises(IntegrityError):
            self.session.commit()

    def test_study_session_requires_module_and_positive_duration(self) -> None:
        module = self._module()
        session = StudySession(
            title="Révision",
            session_date=date(2026, 12, 8),
            duration_minutes=25,
            module=module,
        )
        self.session.add(module)
        self.session.commit()

        self.assertEqual(module.study_sessions, [session])
        self.assertIs(session.module, module)

        invalid_session = StudySession(
            module_id=module.id,
            title="Durée nulle",
            session_date=date(2026, 12, 8),
            duration_minutes=0,
        )
        self.session.add(invalid_session)
        with self.assertRaises(IntegrityError):
            self.session.commit()
        self.session.rollback()

        orphan_session = StudySession(
            module_id=999,
            title="Module absent",
            session_date=date(2026, 12, 8),
            duration_minutes=10,
        )
        self.session.add(orphan_session)
        with self.assertRaises(IntegrityError):
            self.session.commit()
        self.session.rollback()

    def test_profile_preferences_are_one_to_one_with_database_defaults(self) -> None:
        profile = StudentProfile(
            full_name="Profil de test",
            email="test@example.invalid",
        )
        preferences = UserPreferences(profile=profile)
        self.session.add(profile)
        self.session.commit()

        self.assertIs(profile.preferences, preferences)
        self.assertIs(preferences.profile, profile)
        self.assertEqual(preferences.theme, "system")
        self.assertTrue(preferences.notifications_enabled)
        self.assertEqual(preferences.language, "fr")

        duplicate_preferences = UserPreferences(
            profile_id=profile.id,
            theme="dark",
        )
        self.session.add(duplicate_preferences)
        with self.assertRaises(IntegrityError):
            self.session.commit()
        self.session.rollback()

    def test_deleting_module_cascades_to_study_sessions(self) -> None:
        module = self._module()
        session = StudySession(
            title="Révision",
            session_date=date(2026, 12, 8),
            duration_minutes=20,
            module=module,
        )
        self.session.add(module)
        self.session.commit()
        module_id = module.id
        session_id = session.id

        self.session.expunge_all()
        module_to_delete = self.session.get(Module, module_id)
        self.assertIsNotNone(module_to_delete)
        self.session.delete(module_to_delete)
        self.session.commit()

        self.assertIsNone(self.session.get(StudySession, session_id))

    def test_deleting_profile_cascades_to_preferences(self) -> None:
        preferences = UserPreferences()
        profile = StudentProfile(
            full_name="Profil de test",
            email="test@example.invalid",
            preferences=preferences,
        )
        self.session.add(profile)
        self.session.commit()
        profile_id = profile.id
        preferences_id = preferences.id

        self.session.expunge_all()
        profile_to_delete = self.session.get(StudentProfile, profile_id)
        self.assertIsNotNone(profile_to_delete)
        self.session.delete(profile_to_delete)
        self.session.commit()

        self.assertIsNone(self.session.get(UserPreferences, preferences_id))


if __name__ == "__main__":
    unittest.main()
