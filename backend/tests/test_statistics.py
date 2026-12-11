"""Tests des routes de statistiques sur une base SQLite temporaire."""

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
    test_database = tmp_path / "statistics_test.db"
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
    session_date: str,
    duration_minutes: int,
) -> None:
    response = client.post(
        "/study-sessions/",
        json={
            "module_id": module_id,
            "title": f"Révision {session_date}",
            "session_date": session_date,
            "duration_minutes": duration_minutes,
        },
    )
    assert response.status_code == 201


def test_statistics_recalculate_on_the_selected_period(
    client: TestClient,
) -> None:
    module_a = _create_module(
        client,
        name="Module A",
        code="STAT-A",
        coefficient=2,
    )
    module_b = _create_module(
        client,
        name="Module B",
        code="STAT-B",
        coefficient=3,
    )
    _create_module(
        client,
        name="Module vide",
        code="STAT-EMPTY",
        coefficient=20,
    )

    _create_assessment(
        client,
        module_id=module_a,
        title="Janvier",
        score=10,
        assessment_date="2026-01-10",
        study_duration=10,
    )
    _create_assessment(
        client,
        module_id=module_a,
        title="Février",
        score=15,
        assessment_date="2026-02-10",
        study_duration=30,
    )
    _create_assessment(
        client,
        module_id=module_a,
        title="Mars",
        score=20,
        assessment_date="2026-03-10",
        study_duration=60,
    )
    _create_assessment(
        client,
        module_id=module_b,
        title="Projet",
        score=16,
        assessment_date="2026-02-20",
        study_duration=90,
    )
    _create_study_session(
        client,
        module_id=module_a,
        session_date="2026-01-15",
        duration_minutes=100,
    )
    _create_study_session(
        client,
        module_id=module_a,
        session_date="2026-02-05",
        duration_minutes=20,
    )
    _create_study_session(
        client,
        module_id=module_a,
        session_date="2026-03-20",
        duration_minutes=35,
    )
    _create_study_session(
        client,
        module_id=module_b,
        session_date="2026-02-25",
        duration_minutes=15,
    )

    response = client.get(
        "/statistics/",
        params={
            "module_id": module_a,
            "start_date": "2026-02-01",
            "end_date": "2026-03-31",
        },
    )

    assert response.status_code == 200
    data = response.json()
    assert data["total_modules"] == 1
    assert data["total_assessments"] == 2
    assert data["overall_average"] == 17.5
    assert data["total_study_duration"] == 145
    assert data["total_study_sessions"] == 4
    assert data["modules"][0]["average"] == 17.5
    assert data["modules"][0]["evolution"] == 5
    assert data["modules"][0]["assessment_count"] == 2
    assert data["modules"][0]["study_session_count"] == 4
    assert data["modules"][0]["total_study_duration"] == 145
    assert [point["title"] for point in data["evolution"]] == ["Février", "Mars"]

    weighted_response = client.get(
        "/statistics/",
        params={"start_date": "2026-02-01", "end_date": "2026-03-31"},
    )
    assert weighted_response.status_code == 200
    assert weighted_response.json()["overall_average"] == 16.6
    assert weighted_response.json()["total_study_duration"] == 250
    assert weighted_response.json()["total_study_sessions"] == 6


def test_module_statistics_list_and_detail(client: TestClient) -> None:
    module_id = _create_module(
        client,
        name="Module A",
        code="STAT-MODULE",
        coefficient=2,
    )
    _create_assessment(
        client,
        module_id=module_id,
        title="Note",
        score=14,
        assessment_date="2026-05-01",
        study_duration=45,
    )
    _create_study_session(
        client,
        module_id=module_id,
        session_date="2026-05-10",
        duration_minutes=30,
    )

    listing = client.get(
        "/statistics/modules",
        params={"start_date": "2026-05-01", "end_date": "2026-05-31"},
    )
    detail = client.get(
        f"/statistics/modules/{module_id}",
        params={"start_date": "2026-05-01", "end_date": "2026-05-31"},
    )

    assert listing.status_code == 200
    assert len(listing.json()) == 1
    assert listing.json()[0]["average"] == 14
    assert listing.json()[0]["study_session_count"] == 2
    assert listing.json()[0]["total_study_duration"] == 75
    assert detail.status_code == 200
    assert detail.json()["total_study_duration"] == 75


def test_missing_module_returns_404(client: TestClient) -> None:
    assert client.get("/statistics/modules/999").status_code == 404
    assert client.get("/statistics/", params={"module_id": 999}).status_code == 404


def test_invalid_date_period_returns_422(client: TestClient) -> None:
    response = client.get(
        "/statistics/",
        params={"start_date": "2026-04-01", "end_date": "2026-03-01"},
    )

    assert response.status_code == 422


def test_unavailable_averages_and_trends_remain_null(
    client: TestClient,
) -> None:
    module_id = _create_module(
        client,
        name="Module récent",
        code="STAT-NULL",
        coefficient=1,
    )
    _create_assessment(
        client,
        module_id=module_id,
        title="Hors période",
        score=13,
        assessment_date="2025-01-01",
        study_duration=20,
    )
    _create_study_session(
        client,
        module_id=module_id,
        session_date="2026-06-01",
        duration_minutes=25,
    )

    response = client.get(
        "/statistics/",
        params={"start_date": "2026-01-01", "end_date": "2026-12-31"},
    )
    assert response.status_code == 200
    data = response.json()
    assert data["overall_average"] is None
    assert data["total_assessments"] == 0
    assert data["total_study_sessions"] == 1
    assert data["total_study_duration"] == 25
    assert data["modules"][0]["average"] is None
    assert data["modules"][0]["evolution"] is None
    assert data["modules"][0]["study_session_count"] == 1
    assert data["modules"][0]["total_study_duration"] == 25
    assert data["evolution"] == []


def test_statistics_routes_are_registered_in_openapi(client: TestClient) -> None:
    response = client.get("/openapi.json")
    assert response.status_code == 200
    schema = response.json()
    assert "/dashboard/" in schema["paths"]
    assert "/statistics/" in schema["paths"]
    assert "/statistics/modules" in schema["paths"]
    assert "/statistics/modules/{module_id}" in schema["paths"]
    assert schema["paths"]["/dashboard/"]["get"]["tags"] == ["Dashboard"]
    assert schema["paths"]["/statistics/"]["get"]["tags"] == ["Statistics"]
