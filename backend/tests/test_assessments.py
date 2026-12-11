"""Tests des routes assessments sur une base SQLite temporaire."""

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
    """Fournit une base isolée sans démarrer le lifespan de la base réelle."""
    test_database = tmp_path / "assessments_test.db"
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


def _create_module(client: TestClient, code: str) -> int:
    response = client.post(
        "/modules/",
        json={
            "name": f"Module {code}",
            "code": code,
            "coefficient": 2,
        },
    )
    assert response.status_code == 201
    return response.json()["id"]


def _assessment_payload(
    module_id: int,
    *,
    title: str = "Examen",
    score: float = 15,
    assessment_date: str = "2026-05-10",
    study_duration: int = 60,
) -> dict[str, int | float | str]:
    return {
        "module_id": module_id,
        "title": title,
        "score": score,
        "assessment_date": assessment_date,
        "study_duration": study_duration,
    }


def test_assessment_crud_and_module_filter(client: TestClient) -> None:
    first_module_id = _create_module(client, "ASSESS-101")
    second_module_id = _create_module(client, "ASSESS-202")

    older_assessment = client.post(
        "/assessments/",
        json=_assessment_payload(
            first_module_id,
            title="Contrôle continu",
            score=12,
            assessment_date="2026-01-10",
        ),
    )
    newer_assessment = client.post(
        "/assessments/",
        json=_assessment_payload(
            first_module_id,
            title="Examen final",
            score=15,
            assessment_date="2026-05-10",
        ),
    )
    other_module_assessment = client.post(
        "/assessments/",
        json=_assessment_payload(
            second_module_id,
            title="Projet",
            score=18,
            assessment_date="2026-06-10",
        ),
    )

    assert older_assessment.status_code == 201
    assert newer_assessment.status_code == 201
    assert other_module_assessment.status_code == 201
    assert newer_assessment.json()["module_id"] == first_module_id

    listing = client.get("/assessments/")
    assert listing.status_code == 200
    assert [item["title"] for item in listing.json()] == [
        "Projet",
        "Examen final",
        "Contrôle continu",
    ]

    filtered = client.get(
        "/assessments/",
        params={"module_id": first_module_id},
    )
    assert filtered.status_code == 200
    assert [item["title"] for item in filtered.json()] == [
        "Examen final",
        "Contrôle continu",
    ]

    assessment_id = newer_assessment.json()["id"]
    fetched = client.get(f"/assessments/{assessment_id}")
    assert fetched.status_code == 200
    assert fetched.json()["id"] == assessment_id

    updated = client.put(
        f"/assessments/{assessment_id}",
        json={"score": 17, "title": "Examen final corrigé"},
    )
    assert updated.status_code == 200
    assert updated.json()["score"] == 17
    assert updated.json()["title"] == "Examen final corrigé"
    assert updated.json()["module_id"] == first_module_id

    deleted = client.delete(f"/assessments/{assessment_id}")
    assert deleted.status_code == 204
    assert deleted.content == b""
    assert client.get(f"/assessments/{assessment_id}").status_code == 404


def test_creating_assessment_for_missing_module_returns_404(
    client: TestClient,
) -> None:
    response = client.post(
        "/assessments/",
        json=_assessment_payload(999),
    )

    assert response.status_code == 404


def test_assessment_score_over_twenty_returns_422(client: TestClient) -> None:
    module_id = _create_module(client, "ASSESS-SCORE")
    response = client.post(
        "/assessments/",
        json=_assessment_payload(module_id, score=20.1),
    )

    assert response.status_code == 422


def test_negative_study_duration_returns_422(client: TestClient) -> None:
    module_id = _create_module(client, "ASSESS-DURATION")
    response = client.post(
        "/assessments/",
        json=_assessment_payload(module_id, study_duration=-1),
    )

    assert response.status_code == 422


def test_null_required_assessment_update_field_returns_422(
    client: TestClient,
) -> None:
    response = client.put(
        "/assessments/1",
        json={"score": None},
    )

    assert response.status_code == 422


def test_missing_assessment_returns_404_for_read_update_and_delete(
    client: TestClient,
) -> None:
    assert client.get("/assessments/999").status_code == 404
    assert client.put("/assessments/999", json={"score": 10}).status_code == 404
    assert client.delete("/assessments/999").status_code == 404


def test_assessment_routes_are_listed_in_openapi(client: TestClient) -> None:
    response = client.get("/openapi.json")
    assert response.status_code == 200

    schema = response.json()
    assert "/assessments/" in schema["paths"]
    assert "/assessments/{assessment_id}" in schema["paths"]
    assert schema["paths"]["/assessments/"]["get"]["tags"] == ["Assessments"]
    assert schema["paths"]["/assessments/"]["post"]["tags"] == ["Assessments"]


def test_assessment_duration_creates_and_syncs_study_session(
    client: TestClient,
) -> None:
    module_id = _create_module(client, "ASSESS-SESSION")
    created = client.post(
        "/assessments/",
        json=_assessment_payload(
            module_id,
            title="Examen",
            assessment_date="2026-05-10",
            study_duration=90,
        ),
    )
    assert created.status_code == 201
    assessment_id = created.json()["id"]

    sessions = client.get("/study-sessions/").json()
    assert len(sessions) == 1
    session = sessions[0]
    assert session["title"] == "Révision — Examen"
    assert session["session_date"] == "2026-05-10"
    assert session["duration_minutes"] == 90
    session_id = session["id"]

    updated = client.put(
        f"/assessments/{assessment_id}",
        json={
            "title": "Examen corrigé",
            "assessment_date": "2026-05-12",
            "study_duration": 45,
        },
    )
    assert updated.status_code == 200
    sessions = client.get("/study-sessions/").json()
    assert sessions[0]["id"] == session_id
    assert sessions[0]["title"] == "Révision — Examen corrigé"
    assert sessions[0]["session_date"] == "2026-05-12"
    assert sessions[0]["duration_minutes"] == 45

    session_deleted = client.delete(f"/study-sessions/{session_id}")
    assert session_deleted.status_code == 204
    assessment = client.get(f"/assessments/{assessment_id}").json()
    assert assessment["study_duration"] == 0
    assert client.get("/study-sessions/").json() == []

    zeroed = client.put(
        f"/assessments/{assessment_id}",
        json={"study_duration": 30},
    )
    assert zeroed.status_code == 200
    assert len(client.get("/study-sessions/").json()) == 1
    assert client.put(
        f"/assessments/{assessment_id}",
        json={"study_duration": 0},
    ).status_code == 200
    assert client.get("/study-sessions/").json() == []

    client.put(
        f"/assessments/{assessment_id}",
        json={"study_duration": 20},
    )
    assert client.delete(f"/assessments/{assessment_id}").status_code == 204
    assert client.get("/study-sessions/").json() == []

