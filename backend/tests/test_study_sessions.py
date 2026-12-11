"""Tests d'intégration des routes des séances de révision."""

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
    """Utilise une base SQLite isolée pour les tests."""
    test_database = tmp_path / "study_sessions_test.db"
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


def _study_session_payload(
    module_id: int,
    *,
    title: str = "Révision des fonctions",
    session_date: str = "2026-05-10",
    duration_minutes: int = 45,
    description: str | None = "Exercices pratiques",
) -> dict[str, int | str | None]:
    return {
        "module_id": module_id,
        "title": title,
        "session_date": session_date,
        "duration_minutes": duration_minutes,
        "description": description,
    }


def test_study_session_crud_and_module_filter(client: TestClient) -> None:
    first_module_id = _create_module(client, "SESSION-101")
    second_module_id = _create_module(client, "SESSION-202")

    first_session = client.post(
        "/study-sessions/",
        json=_study_session_payload(
            first_module_id,
            title="Révision initiale",
            session_date="2026-01-10",
        ),
    )
    newer_session = client.post(
        "/study-sessions/",
        json=_study_session_payload(
            first_module_id,
            title="Révision avancée",
            session_date="2026-05-10",
        ),
    )
    other_module_session = client.post(
        "/study-sessions/",
        json=_study_session_payload(
            second_module_id,
            title="Révision autre module",
        ),
    )

    assert first_session.status_code == 201
    assert newer_session.status_code == 201
    assert other_module_session.status_code == 201
    created = newer_session.json()
    session_id = created["id"]
    assert created["module_id"] == first_module_id
    assert created["title"] == "Révision avancée"
    assert created["session_date"] == "2026-05-10"
    assert created["duration_minutes"] == 45
    assert created["description"] == "Exercices pratiques"
    assert created["created_at"]

    listing = client.get("/study-sessions/")
    assert listing.status_code == 200
    assert [item["title"] for item in listing.json()] == [
        "Révision autre module",
        "Révision avancée",
        "Révision initiale",
    ]

    filtered = client.get(
        "/study-sessions/",
        params={"module_id": first_module_id},
    )
    assert filtered.status_code == 200
    assert [item["title"] for item in filtered.json()] == [
        "Révision avancée",
        "Révision initiale",
    ]

    fetched = client.get(f"/study-sessions/{session_id}")
    assert fetched.status_code == 200
    assert fetched.json()["id"] == session_id

    updated = client.put(
        f"/study-sessions/{session_id}",
        json={
            "title": "Révision corrigée",
            "duration_minutes": 60,
            "description": None,
        },
    )
    assert updated.status_code == 200
    assert updated.json()["title"] == "Révision corrigée"
    assert updated.json()["duration_minutes"] == 60
    assert updated.json()["description"] is None
    assert updated.json()["module_id"] == first_module_id

    deleted = client.delete(f"/study-sessions/{session_id}")
    assert deleted.status_code == 204
    assert deleted.content == b""
    assert client.get(f"/study-sessions/{session_id}").status_code == 404


def test_missing_module_returns_not_found(client: TestClient) -> None:
    response = client.post(
        "/study-sessions/",
        json=_study_session_payload(999),
    )

    assert response.status_code == 404
    assert response.json()["detail"] == "Le module 999 est introuvable."


def test_updating_to_missing_module_returns_not_found(
    client: TestClient,
) -> None:
    module_id = _create_module(client, "SESSION-UPDATE")
    created = client.post(
        "/study-sessions/",
        json=_study_session_payload(module_id),
    )

    updated = client.put(
        f"/study-sessions/{created.json()['id']}",
        json={"module_id": 999},
    )

    assert updated.status_code == 404
    assert updated.json()["detail"] == "Le module 999 est introuvable."


@pytest.mark.parametrize("duration_minutes", [0, -1])
def test_non_positive_duration_is_rejected(
    client: TestClient,
    duration_minutes: int,
) -> None:
    module_id = _create_module(client, f"SESSION-DURATION-{duration_minutes}")

    response = client.post(
        "/study-sessions/",
        json=_study_session_payload(
            module_id,
            duration_minutes=duration_minutes,
        ),
    )

    assert response.status_code == 422


def test_non_positive_duration_update_is_rejected(client: TestClient) -> None:
    module_id = _create_module(client, "SESSION-UPDATE-DURATION")
    created = client.post(
        "/study-sessions/",
        json=_study_session_payload(module_id),
    )

    response = client.put(
        f"/study-sessions/{created.json()['id']}",
        json={"duration_minutes": 0},
    )

    assert response.status_code == 422


def test_missing_study_session_returns_not_found_for_all_operations(
    client: TestClient,
) -> None:
    assert client.get("/study-sessions/999").status_code == 404
    assert (
        client.put("/study-sessions/999", json={"title": "Séance"})
        .status_code
        == 404
    )
    assert client.delete("/study-sessions/999").status_code == 404


def test_deleting_module_cascades_to_its_study_sessions(
    client: TestClient,
) -> None:
    module_id = _create_module(client, "SESSION-CASCADE")
    created = client.post(
        "/study-sessions/",
        json=_study_session_payload(module_id),
    )
    session_id = created.json()["id"]

    deleted_module = client.delete(f"/modules/{module_id}")

    assert deleted_module.status_code == 204
    assert client.get(f"/study-sessions/{session_id}").status_code == 404
    assert client.get("/study-sessions/").json() == []


def test_study_session_routes_are_listed_in_openapi(client: TestClient) -> None:
    response = client.get("/openapi.json")

    assert response.status_code == 200
    paths = response.json()["paths"]
    assert "/study-sessions/" in paths
    assert "/study-sessions/{session_id}" in paths
    assert paths["/study-sessions/"]["get"]["tags"] == ["Study Sessions"]
    assert paths["/study-sessions/"]["post"]["tags"] == ["Study Sessions"]
    assert paths["/study-sessions/{session_id}"]["delete"]["tags"] == [
        "Study Sessions"
    ]



def test_linked_session_uses_assessment_module_and_date(client: TestClient) -> None:
    module_id = _create_module(client, "LINKED")
    other_module_id = _create_module(client, "OTHER")
    response = client.post(
        "/assessments/",
        json={
            "module_id": module_id,
            "title": "Examen",
            "score": 12,
            "assessment_date": "2026-05-10",
            "study_duration": 45,
        },
    )
    assert response.status_code == 201
    assessment_id = response.json()["id"]
    linked, = client.get("/study-sessions/").json()
    assert linked["assessment_id"] == assessment_id
    url = f"/study-sessions/{linked['id']}"

    for payload in ({"module_id": other_module_id}, {"session_date": "2026-05-11"}):
        assert client.put(url, json=payload).status_code == 422
    assert client.get(url).json() == linked

    updated = client.put(url, json={"title": "Révision personnelle", "duration_minutes": 60})
    assert updated.status_code == 200
    assert updated.json()["duration_minutes"] == 60
    assert client.get(f"/assessments/{assessment_id}").json()["study_duration"] == 60

    assert client.put(f"/assessments/{assessment_id}", json={"score": 15}).status_code == 200
    assert client.get(url).json()["title"] == "Révision personnelle"
