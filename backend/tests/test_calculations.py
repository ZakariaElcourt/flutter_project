"""Tests de calculs pédagogiques sur une base SQLite temporaire."""

from collections.abc import Iterator
from datetime import date
from pathlib import Path

import pytest
from sqlalchemy import URL, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database.base import Base
from app.models import Assessment, Module, StudySession, User
from app.services.calculation_service import (
    calculate_grade_evolution,
    calculate_module_average,
    calculate_total_study_duration,
    calculate_weighted_average,
    get_general_statistics,
    get_module_statistics,
    study_duration_to_hours_minutes,
)


@pytest.fixture
def db(tmp_path: Path) -> Iterator[Session]:
    """Crée un fichier SQLite isolé pour chaque test."""
    test_database = tmp_path / "calculations_test.db"
    test_engine = create_engine(
        URL.create("sqlite", database=str(test_database)),
        connect_args={"check_same_thread": False},
    )
    Base.metadata.create_all(bind=test_engine)
    test_session_factory = sessionmaker(
        bind=test_engine,
        autoflush=False,
        autocommit=False,
    )
    session = test_session_factory()
    try:
        yield session
    finally:
        session.rollback()
        session.close()
        test_engine.dispose()


@pytest.fixture
def user(db: Session) -> User:
    """Crée un utilisateur propriétaire pour les tests de calcul."""
    account = User(
        email="calc@example.com",
        hashed_password="x" * 60,
        is_active=True,
    )
    db.add(account)
    db.flush()
    return account


def _module(
    db: Session,
    *,
    user_id: int,
    name: str,
    code: str,
    coefficient: float = 1,
) -> Module:
    module = Module(
        name=name,
        code=code,
        coefficient=coefficient,
        user_id=user_id,
    )
    db.add(module)
    db.flush()
    return module


def _assessment(
    db: Session,
    module: Module,
    *,
    score: float,
    assessment_date: date,
    study_duration: int = 0,
) -> Assessment:
    assessment = Assessment(
        module_id=module.id,
        user_id=module.user_id,
        title=f"Évaluation {assessment_date.isoformat()}",
        score=score,
        assessment_date=assessment_date,
        study_duration=study_duration,
    )
    db.add(assessment)
    db.flush()
    return assessment


def _study_session(
    db: Session,
    module: Module,
    *,
    duration_minutes: int,
    session_date: date,
) -> StudySession:
    study_session = StudySession(
        module_id=module.id,
        user_id=module.user_id,
        title=f"Révision {session_date.isoformat()}",
        session_date=session_date,
        duration_minutes=duration_minutes,
    )
    db.add(study_session)
    db.flush()
    return study_session


def test_module_without_assessments_has_no_average(
    db: Session,
    user: User,
) -> None:
    module = _module(db, user_id=user.id, name="Sans note", code="CALC-001")

    assert calculate_module_average(db, module.id, user_id=user.id) is None

    statistics = get_module_statistics(db, user_id=user.id)[0]
    assert statistics.average is None
    assert statistics.evolution is None
    assert statistics.best_score is None
    assert statistics.lowest_score is None


def test_module_average_is_rounded_to_two_decimals(
    db: Session,
    user: User,
) -> None:
    module = _module(db, user_id=user.id, name="Moyenne", code="CALC-002")
    for day, score in enumerate((12, 14, 16), start=1):
        _assessment(
            db,
            module,
            score=score,
            assessment_date=date(2026, 1, day),
        )

    assert calculate_module_average(db, module.id, user_id=user.id) == 14
    statistics = get_module_statistics(db, user_id=user.id)[0]
    assert statistics.assessment_count == 3
    assert statistics.evolution == 2
    assert statistics.best_score == 16
    assert statistics.lowest_score == 12


def test_evolution_is_none_for_one_assessment(
    db: Session,
    user: User,
) -> None:
    module = _module(db, user_id=user.id, name="Une note", code="CALC-003")
    _assessment(
        db,
        module,
        score=12,
        assessment_date=date(2026, 1, 1),
    )

    assert calculate_grade_evolution(db, module.id, user_id=user.id) is None
    assert get_module_statistics(db, user_id=user.id)[0].evolution is None


@pytest.mark.parametrize(
    ("scores", "expected_evolution"),
    [((12, 15), 3), ((15, 12), -3)],
)
def test_evolution_compares_the_two_most_recent_assessments(
    db: Session,
    user: User,
    scores: tuple[float, float],
    expected_evolution: float,
) -> None:
    module = _module(
        db,
        user_id=user.id,
        name="Évolution",
        code=f"CALC-{scores[0]}-{scores[1]}",
    )
    _assessment(
        db,
        module,
        score=scores[0],
        assessment_date=date(2026, 1, 1),
    )
    _assessment(
        db,
        module,
        score=scores[1],
        assessment_date=date(2026, 1, 2),
    )

    assert (
        calculate_grade_evolution(db, module.id, user_id=user.id)
        == expected_evolution
    )
    assert get_module_statistics(db, user_id=user.id)[0].evolution == expected_evolution


def test_weighted_average_ignores_modules_without_assessments(
    db: Session,
    user: User,
) -> None:
    module_a = _module(
        db, user_id=user.id, name="Module A", code="CALC-A", coefficient=2
    )
    module_b = _module(
        db, user_id=user.id, name="Module B", code="CALC-B", coefficient=3
    )
    _module(
        db, user_id=user.id, name="Module vide", code="CALC-EMPTY", coefficient=100
    )

    for module, score in ((module_a, 12), (module_b, 16)):
        _assessment(
            db,
            module,
            score=score,
            assessment_date=date(2026, 1, 1),
        )

    assert calculate_weighted_average(db, user_id=user.id) == 14.4
    assert get_general_statistics(db, user_id=user.id).overall_average == 14.4
    statistics = get_module_statistics(db, user_id=user.id)
    assert len(statistics) == 3
    empty_module_statistics = next(
        item for item in statistics if item.code == "CALC-EMPTY"
    )
    assert empty_module_statistics.average is None
    assert empty_module_statistics.assessment_count == 0


def test_total_study_duration_and_hours_minutes_conversion(
    db: Session,
    user: User,
) -> None:
    module = _module(db, user_id=user.id, name="Durées", code="CALC-DURATION")
    for day, duration in enumerate((60, 30, 90), start=1):
        _assessment(
            db,
            module,
            score=10,
            assessment_date=date(2026, 2, day),
            study_duration=duration,
        )

    _study_session(
        db,
        module,
        duration_minutes=75,
        session_date=date(2026, 2, 10),
    )
    _study_session(
        db,
        module,
        duration_minutes=45,
        session_date=date(2026, 2, 11),
    )

    assert calculate_total_study_duration(db, user_id=user.id) == 120
    assert study_duration_to_hours_minutes(120) == (2, 0)
    general = get_general_statistics(db, user_id=user.id)
    assert general.total_study_duration == 120
    assert general.total_study_sessions == 2
    assert (general.study_hours, general.study_minutes) == (2, 0)
    module_statistics = get_module_statistics(db, user_id=user.id)[0]
    assert module_statistics.total_study_duration == 120
    assert module_statistics.study_session_count == 2


def test_study_duration_uses_sessions_and_filters_by_session_date(
    db: Session,
    user: User,
) -> None:
    module_a = _module(
        db, user_id=user.id, name="Module A", code="CALC-SESSION-A"
    )
    module_b = _module(
        db, user_id=user.id, name="Module B", code="CALC-SESSION-B"
    )
    _assessment(
        db,
        module_a,
        score=12,
        assessment_date=date(2026, 1, 1),
        study_duration=400,
    )
    _study_session(
        db,
        module_a,
        duration_minutes=30,
        session_date=date(2026, 1, 15),
    )
    _study_session(
        db,
        module_a,
        duration_minutes=90,
        session_date=date(2026, 2, 15),
    )
    _study_session(
        db,
        module_b,
        duration_minutes=45,
        session_date=date(2026, 2, 20),
    )

    assert calculate_total_study_duration(db, user_id=user.id) == 165
    assert (
        calculate_total_study_duration(
            db, user_id=user.id, module_id=module_a.id
        )
        == 120
    )
    assert (
        calculate_total_study_duration(
            db,
            user_id=user.id,
            start_date=date(2026, 2, 1),
            end_date=date(2026, 2, 28),
        )
        == 135
    )
    filtered_statistics = get_general_statistics(
        db,
        user_id=user.id,
        start_date=date(2026, 2, 1),
        end_date=date(2026, 2, 28),
    )
    assert filtered_statistics.total_study_duration == 135
    assert filtered_statistics.total_study_sessions == 2


def test_weighted_average_is_none_without_any_assessed_module(
    db: Session,
    user: User,
) -> None:
    _module(
        db, user_id=user.id, name="Module vide", code="CALC-NONE", coefficient=3
    )

    assert calculate_weighted_average(db, user_id=user.id) is None
    assert get_general_statistics(db, user_id=user.id).overall_average is None


def test_calculations_are_isolated_per_user(db: Session, user: User) -> None:
    other = User(email="other@example.com", hashed_password="y" * 60, is_active=True)
    db.add(other)
    db.flush()

    m1 = _module(db, user_id=user.id, name="U1", code="ISO-1", coefficient=2)
    m2 = _module(db, user_id=other.id, name="U2", code="ISO-1", coefficient=5)
    _assessment(db, m1, score=10, assessment_date=date(2026, 1, 1))
    _assessment(db, m2, score=20, assessment_date=date(2026, 1, 1))
    _study_session(db, m1, duration_minutes=30, session_date=date(2026, 1, 2))
    _study_session(db, m2, duration_minutes=200, session_date=date(2026, 1, 2))

    assert calculate_weighted_average(db, user_id=user.id) == 10.0
    assert calculate_total_study_duration(db, user_id=user.id) == 30
    assert calculate_module_average(db, m2.id, user_id=user.id) is None
