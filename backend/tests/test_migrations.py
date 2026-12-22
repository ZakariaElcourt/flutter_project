"""Tests de migration Alembic sur une base SQLite temporaire."""

from pathlib import Path
from datetime import date

import pytest
from alembic import command
from alembic.config import Config
from sqlalchemy import URL, create_engine, inspect, text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database.init_db import init_db
from app.models import Assessment, Module


def test_additive_migration_preserves_existing_schema_and_data(tmp_path) -> None:
    database_path = tmp_path / "migration_test.db"
    database_url = URL.create("sqlite", database=str(database_path))
    engine = create_engine(database_url)

    try:
        with engine.begin() as conn:
            conn.execute(
                text(
                    """
                    CREATE TABLE modules (
                        id INTEGER NOT NULL PRIMARY KEY,
                        name VARCHAR(150) NOT NULL,
                        code VARCHAR(50) NOT NULL,
                        coefficient FLOAT NOT NULL,
                        description TEXT,
                        created_at DATETIME NOT NULL,
                        CONSTRAINT uq_modules_code UNIQUE (code)
                    )
                    """
                )
            )
            conn.execute(
                text(
                    """
                    CREATE TABLE assessments (
                        id INTEGER NOT NULL PRIMARY KEY,
                        module_id INTEGER NOT NULL REFERENCES modules(id) ON DELETE CASCADE,
                        title VARCHAR(200) NOT NULL,
                        score FLOAT NOT NULL,
                        assessment_date DATE NOT NULL,
                        study_duration INTEGER NOT NULL,
                        notes TEXT,
                        created_at DATETIME NOT NULL
                    )
                    """
                )
            )
            conn.execute(
                text(
                    "INSERT INTO modules (id, name, code, coefficient, created_at) "
                    "VALUES "
                    "(1, 'Module temporaire', 'MIGRATION-TEST', 2.0, '2026-01-15 00:00:00'), "
                    "(2, 'Second module', 'MIGRATION-TEST-2', 3.0, '2026-01-16 00:00:00')"
                )
            )
            conn.execute(
                text(
                    "INSERT INTO assessments (id, module_id, title, score, assessment_date, study_duration, created_at) "
                    "VALUES "
                    "(1, 1, 'Évaluation temporaire', 14.0, '2026-01-15', 45, '2026-01-15 00:00:00'), "
                    "(2, 1, 'Évaluation 2', 16.5, '2026-01-20', 60, '2026-01-20 00:00:00'), "
                    "(3, 2, 'Évaluation 3', 12.0, '2026-01-22', 30, '2026-01-22 00:00:00')"
                )
            )
        module_id = 1
        assessment_id = 1

        before_inspector = inspect(engine)
        existing_columns = {
            table: [column["name"] for column in before_inspector.get_columns(table)]
            for table in ("modules", "assessments")
        }
        engine.dispose()

        backend_path = Path(__file__).resolve().parents[1]
        alembic_config = Config(str(backend_path / "alembic.ini"))
        alembic_config.attributes["database_path"] = database_path
        command.upgrade(alembic_config, "head")
        command.stamp(alembic_config, "b7c1d2e3f4a5")
        command.upgrade(alembic_config, "head")

        migrated_engine = create_engine(database_url)
        try:
            inspector = inspect(migrated_engine)
            table_names = set(inspector.get_table_names())
            assert {
                "users",
                "modules",
                "assessments",
                "student_profile",
                "study_sessions",
                "user_preferences",
                "semesters",
                "exams",
                "practice_decks",
                "practice_attempts",
                "focus_receipts",
                "revoked_tokens",
                "alembic_version",
            } <= table_names
            for table in ("modules", "assessments"):
                migrated_cols = {
                    column["name"] for column in inspector.get_columns(table)
                }
                assert set(existing_columns[table]) <= migrated_cols
                assert "user_id" in migrated_cols

            with migrated_engine.connect() as connection:
                restored = connection.execute(
                    text(
                        "SELECT assessment_id, module_id, session_date, duration_minutes "
                        "FROM study_sessions ORDER BY assessment_id"
                    )
                ).all()
                assert restored == [
                    (1, 1, "2026-01-15", 45),
                    (2, 1, "2026-01-20", 60),
                    (3, 2, "2026-01-22", 30),
                ]

            with Session(migrated_engine) as session:
                persisted_module = session.get(Module, module_id)
                assert persisted_module is not None
                assert persisted_module.code == "MIGRATION-TEST"
                assert persisted_module.user_id is None
                persisted_module_2 = session.get(Module, 2)
                assert persisted_module_2 is not None
                assert persisted_module_2.code == "MIGRATION-TEST-2"

                persisted_assessment = session.get(Assessment, assessment_id)
                assert persisted_assessment is not None
                assert persisted_assessment.score == 14.0
                assert persisted_assessment.module_id == module_id
                assert persisted_assessment.user_id is None

                persisted_assessment_2 = session.get(Assessment, 2)
                assert persisted_assessment_2 is not None
                assert persisted_assessment_2.score == 16.5
                assert persisted_assessment_2.module_id == 1

                persisted_assessment_3 = session.get(Assessment, 3)
                assert persisted_assessment_3 is not None
                assert persisted_assessment_3.score == 12.0
                assert persisted_assessment_3.module_id == 2

            study_session_fks = inspector.get_foreign_keys("study_sessions")
            assert any(
                foreign_key["referred_table"] == "modules"
                and foreign_key["options"].get("ondelete") == "CASCADE"
                for foreign_key in study_session_fks
            )
            assert any(
                constraint["sqltext"] == "duration_minutes > 0"
                for constraint in inspector.get_check_constraints("study_sessions")
            )
            assert any(
                constraint["name"] == "uq_user_preferences_profile_id"
                for constraint in inspector.get_unique_constraints("user_preferences")
            )
            assert any(
                index["name"] == "ix_study_sessions_module_date"
                for index in inspector.get_indexes("study_sessions")
            )
            study_session_columns = {
                column["name"]
                for column in inspector.get_columns("study_sessions")
            }
            assert "assessment_id" in study_session_columns
            assert any(
                foreign_key["referred_table"] == "assessments"
                and foreign_key["constrained_columns"] == ["assessment_id"]
                and foreign_key["options"].get("ondelete") == "CASCADE"
                for foreign_key in inspector.get_foreign_keys("study_sessions")
            )
            unique_names = {
                constraint["name"]
                for constraint in inspector.get_unique_constraints("study_sessions")
            }
            unique_names.update(
                index["name"]
                for index in inspector.get_indexes("study_sessions")
                if index.get("unique")
            )
            assert "uq_study_sessions_assessment_id" in unique_names

            with migrated_engine.begin() as connection:
                connection.execute(
                    text(
                        "INSERT INTO student_profile "
                        "(full_name, email, created_at, updated_at) "
                        "VALUES ('Profil de test', 'migration@example.invalid', "
                        "'2026-01-01 00:00:00', '2026-01-01 00:00:00')"
                    )
                )
                profile_id = connection.execute(
                    text("SELECT id FROM student_profile")
                ).scalar_one()
                connection.execute(
                    text(
                        "INSERT INTO user_preferences (profile_id, updated_at) "
                        "VALUES (:profile_id, '2026-01-01 00:00:00')"
                    ),
                    {"profile_id": profile_id},
                )
                preferences = connection.execute(
                    text(
                        "SELECT theme, notifications_enabled, language "
                        "FROM user_preferences WHERE profile_id = :profile_id"
                    ),
                    {"profile_id": profile_id},
                ).one()
                assert preferences == ("system", 1, "fr")

            with pytest.raises(IntegrityError):
                with migrated_engine.begin() as connection:
                    connection.execute(
                        text(
                            "INSERT INTO study_sessions "
                            "(module_id, title, session_date, duration_minutes, created_at) "
                            "VALUES (:module_id, 'Séance invalide', '2026-01-01', "
                            "0, '2026-01-01 00:00:00')"
                        ),
                        {"module_id": module_id},
                    )

            with pytest.raises(IntegrityError):
                with migrated_engine.begin() as connection:
                    connection.execute(
                        text(
                            "INSERT INTO study_sessions "
                            "(module_id, title, session_date, duration_minutes, created_at) "
                            "VALUES (-1, 'Séance sans module', '2026-01-01', "
                            "20, '2026-01-01 00:00:00')"
                        ),
                    )

            for invalid_profile_id in (profile_id, -1):
                with pytest.raises(IntegrityError):
                    with migrated_engine.begin() as connection:
                        connection.execute(
                            text(
                                "INSERT INTO user_preferences "
                                "(profile_id, updated_at) "
                                "VALUES (:profile_id, '2026-01-01 00:00:00')"
                            ),
                            {"profile_id": invalid_profile_id},
                        )

            with migrated_engine.connect() as connection:
                assert connection.exec_driver_sql(
                    "PRAGMA foreign_keys"
                ).scalar_one() == 1
                assert connection.exec_driver_sql(
                    "PRAGMA integrity_check"
                ).scalar_one() == "ok"
                assert connection.exec_driver_sql(
                    "PRAGMA foreign_key_check"
                ).all() == []
        finally:
            migrated_engine.dispose()
    finally:
        engine.dispose()
