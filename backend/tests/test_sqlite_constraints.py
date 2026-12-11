"""Vérification de PRAGMA foreign_keys=ON, des contraintes FK et des cascades SQLite."""

import pytest
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.database.base import Base
from app.database.connection import SessionLocal, engine
from app.models import Assessment, Module, StudySession, User


def test_sqlite_pragma_foreign_keys_is_enabled() -> None:
    with engine.connect() as conn:
        value = conn.execute(text("PRAGMA foreign_keys")).scalar_one()
    assert value == 1


def test_sqlite_foreign_key_and_cascade_enforced(tmp_path) -> None:
    from sqlalchemy import create_engine, event
    from sqlalchemy.orm import sessionmaker

    db_path = tmp_path / "fk_test.db"
    test_engine = create_engine(f"sqlite:///{db_path}")

    @event.listens_for(test_engine, "connect")
    def _enable_fk(dbapi_conn, _rec) -> None:
        cur = dbapi_conn.cursor()
        cur.execute("PRAGMA foreign_keys=ON")
        cur.close()

    Base.metadata.create_all(bind=test_engine)
    TestSession = sessionmaker(bind=test_engine, autoflush=False, autocommit=False)

    with TestSession() as db:
        # 1. Insertion avec module_id inexistant doit échouer par FK SQLite
        with pytest.raises(IntegrityError):
            db.execute(
                text(
                    "INSERT INTO study_sessions (module_id, user_id, title, session_date, duration_minutes, created_at) "
                    "VALUES (9999, NULL, 'Orphan', '2026-01-01', 30, '2026-01-01 00:00:00')"
                )
            )
            db.commit()
        db.rollback()

        # 2. Suppression SQL directe d'un module doit cascader vers assessments et study_sessions
        user = User(email="fk@example.com", hashed_password="x" * 60, is_active=True)
        db.add(user)
        db.commit()
        db.refresh(user)

        mod = Module(name="Math", code="M101", coefficient=1.0, user_id=user.id)
        db.add(mod)
        db.commit()
        db.refresh(mod)

        db.execute(
            text(
                "INSERT INTO assessments (module_id, user_id, title, score, assessment_date, study_duration, created_at) "
                "VALUES (:m, :u, 'Exam', 15.0, '2026-01-02', 0, '2026-01-02 00:00:00')"
            ),
            {"m": mod.id, "u": user.id},
        )
        db.execute(
            text(
                "INSERT INTO study_sessions (module_id, user_id, title, session_date, duration_minutes, created_at) "
                "VALUES (:m, :u, 'Rev', '2026-01-02', 45, '2026-01-02 00:00:00')"
            ),
            {"m": mod.id, "u": user.id},
        )
        db.commit()

        db.execute(text("DELETE FROM modules WHERE id = :m"), {"m": mod.id})
        db.commit()

        assert db.execute(text("SELECT COUNT(*) FROM assessments")).scalar_one() == 0
        assert db.execute(text("SELECT COUNT(*) FROM study_sessions")).scalar_one() == 0

    test_engine.dispose()
