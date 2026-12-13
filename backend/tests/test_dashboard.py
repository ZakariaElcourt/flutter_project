"""Tests de l'API Dashboard sur une base SQLite temporaire."""

from collections.abc import Iterator
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import URL, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database.base import Base
from app.database.connection import get_db
from app.main import app
from tests.auth_test_utils import authenticated_headers


@pytest.fixture
def client(tmp_path: Path) -> Iterator[TestClient]:
    """Utilise une base de test séparée de learning.db."""
    test_database = tmp_path / "dashboard_test.db"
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

    def override_get_db() -> Iterator[Session]:
        database = test_session_factory()
        try:
            yield database
        finally:
            database.close()

    app.dependency_overrides[get_db] = override_get_db
    try:
        yield TestClient(app, headers=authenticated_headers(test_session_factory))
    finally:
        app.dependency_overrides.pop(get_db, None)
        test_engine.dispose()


def _create_module(
    client: TestClient,
    *,
    name: str,
    code: str,
    coefficient: float,
) -> int:
    response = client.post(
        "/modules/",
        json={"name": name, "code": code, "coefficient": coefficient},
    )
    assert response.status_code == 201
    return response.json()["id"]


def _create_assessment(
    client: TestClient,
    *,
    module_id: int,
    title: str,
    score: float,
    assessment_date: str,
    study_duration: int,
) -> None:
    response = client.post(
        "/assessments/",
        json={
            "module_id": module_id,
            "title": title,
            "score": score,
            "assessment_date": assessment_date,
            "study_duration": study_duration,
        },
    )
    assert response.status_code == 201


def _create_study_session(
    client: TestClient,
    *,
    module_id: int,
    title: str,
    session_date: str,
    duration_minutes: int,
) -> None:
    response = client.post(
        "/study-sessions/",
        json={
            "module_id": module_id,
            "title": title,
            "session_date": session_date,
            "duration_minutes": duration_minutes,
        },
    )
    assert response.status_code == 201


def test_dashboard_without_data_has_empty_values(client: TestClient) -> None:
    response = client.get("/dashboard/")

    assert response.status_code == 200
    data = response.json()
    assert data["total_modules"] == 0
    assert data["total_assessments"] == 0
    assert data["total_study_sessions"] == 0
    assert data["overall_average"] is None
    assert data["total_study_minutes"] == 0
    assert data["total_study_hours"] == 0
    assert data["modules"] == []
    assert data["recent_assessments"] == []
    assert data["grade_evolution"] == []


def test_dashboard_uses_real_modules_and_assessments(client: TestClient) -> None:
    module_a = _create_module(
        client,
        name="Module A",
        code="DASH-A",
        coefficient=2,
    )
    module_b = _create_module(
        client,
        name="Module B",
        code="DASH-B",
        coefficient=3,
    )
    _create_module(
        client,
        name="Module sans note",
        code="DASH-EMPTY",
        coefficient=10,
    )

    records = [
        (module_a, "A1", 10, "2026-01-01", 60),
        (module_a, "A2", 12, "2026-02-01", 30),
        (module_a, "A3", 14, "2026-03-01", 90),
        (module_b, "B1", 14, "2026-01-15", 15),
        (module_b, "B2", 16, "2026-02-15", 20),
        (module_b, "B3", 18, "2026-03-15", 10),
    ]
    for module_id, title, score, assessment_date, duration in records:
        _create_assessment(
            client,
            module_id=module_id,
            title=title,
            score=score,
            assessment_date=assessment_date,
            study_duration=duration,
        )

    sessions = [
        (module_a, "A session 1", "2026-01-05", 100),
        (module_a, "A session 2", "2026-02-05", 80),
        (module_b, "B session 1", "2026-03-05", 35),
    ]
    for module_id, title, session_date, duration in sessions:
        _create_study_session(
            client,
            module_id=module_id,
            title=title,
            session_date=session_date,
            duration_minutes=duration,
        )

    response = client.get("/dashboard/")
    assert response.status_code == 200
    data = response.json()

    assert data["total_modules"] == 3
    assert data["total_assessments"] == 6
    assert data["total_study_sessions"] == 9
    assert data["overall_average"] == 14.4
    assert data["total_study_minutes"] == 440
    assert data["total_study_hours"] == 7.33
    assert data["total_study_time"] == "7 h 20 min"
    assert [item["title"] for item in data["recent_assessments"]] == [
        "B3",
        "A3",
        "B2",
        "A2",
        "B1",
    ]
    recent = data["recent_study_sessions"]
    assert [item["session_date"] for item in recent] == [
        "2026-03-15", "2026-03-05", "2026-03-01", "2026-02-15", "2026-02-05"
    ]
    assert recent[1]["module_name"] == "Module B"
    assert recent[1]["duration_minutes"] == 35

    module_detail = client.get(f"/modules/{module_a}").json()
    assert module_detail["assessment_count"] == 3
    assert module_detail["study_session_count"] == 5

    assert len(data["grade_evolution"]) == 6
    assert [
        point["assessment_date"] for point in data["grade_evolution"]
    ] == sorted(point["assessment_date"] for point in data["grade_evolution"])

    module_a_data = next(item for item in data["modules"] if item["id"] == module_a)
    assert module_a_data["average"] == 12
    assert module_a_data["trend"] == 2
    assert module_a_data["study_duration"] == 360
    assert module_a_data["study_session_count"] == 5
    assert module_a_data["best_score"] == 14
    assert module_a_data["lowest_score"] == 10

    empty_module_data = next(
        item for item in data["modules"] if item["code"] == "DASH-EMPTY"
    )
    assert empty_module_data["average"] is None
    assert empty_module_data["trend"] is None
    assert empty_module_data["study_duration"] == 0
    assert empty_module_data["study_session_count"] == 0
