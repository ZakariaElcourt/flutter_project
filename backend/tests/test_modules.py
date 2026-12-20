"""Tests d'intégration des routes modules avec une base SQLite temporaire."""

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
    """Utilise une base isolée pour que les tests ne touchent pas learning.db."""
    test_database = tmp_path / "modules_test.db"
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
        # Ne pas démarrer le lifespan : il initialise la base de développement.
        yield TestClient(app, headers=authenticated_headers(test_session_factory))
    finally:
        app.dependency_overrides.pop(get_db, None)
        test_engine.dispose()


def _module_payload(
    *,
    name: str = "Algorithmes",
    code: str = "ALGO-101",
    coefficient: float = 2.5,
) -> dict[str, str | float]:
    return {
        "name": name,
        "code": code,
        "coefficient": coefficient,
        "description": "Cours et travaux pratiques",
    }


def test_module_average_tracks_assessments_in_list_and_details(client: TestClient) -> None:
    module_id = client.post("/modules/", json=_module_payload()).json()["id"]
    assert client.get("/modules/").json()[0]["average"] is None
    for score in (10, 17):
        response = client.post("/assessments/", json={
            "module_id": module_id, "title": f"Test {score}", "score": score,
            "assessment_date": "2026-11-01", "study_duration": 15,
        })
        assert response.status_code == 201
    assert client.get("/modules/").json()[0]["average"] == 13.5
    assert client.get(f"/modules/{module_id}").json()["average"] == 13.5
    assert client.delete(f"/assessments/{response.json()['id']}").status_code == 204
    assert client.get("/modules/").json()[0]["average"] == 10


def test_module_crud_lifecycle(client: TestClient) -> None:
    created = client.post("/modules/", json=_module_payload())
    assert created.status_code == 201
    module = created.json()
    module_id = module["id"]
    assert module["name"] == "Algorithmes"
    assert module["code"] == "ALGO-101"
    assert module["created_at"]

    listing = client.get("/modules/")
    assert listing.status_code == 200
    assert [item["id"] for item in listing.json()] == [module_id]

    fetched = client.get(f"/modules/{module_id}")
    assert fetched.status_code == 200
    assert fetched.json()["id"] == module_id

    updated = client.put(
        f"/modules/{module_id}",
        json={"name": "Algorithmique avancée"},
    )
    assert updated.status_code == 200
    assert updated.json()["name"] == "Algorithmique avancée"
    assert updated.json()["code"] == "ALGO-101"
    assert updated.json()["coefficient"] == 2.5

    deleted = client.delete(f"/modules/{module_id}")
    assert deleted.status_code == 204
    assert deleted.content == b""
    assert client.get(f"/modules/{module_id}").status_code == 404


def test_missing_module_returns_404_for_read_update_and_delete(
    client: TestClient,
) -> None:
    assert client.get("/modules/999").status_code == 404
    assert client.put("/modules/999", json={"name": "Absent"}).status_code == 404
    assert client.delete("/modules/999").status_code == 404


@pytest.mark.parametrize("name,code", [
    ("Réseaux mobiles", "RM2"),
    ("  RÉSEAUX   mobiles ", "RM2"),
    ("Autre module", "rm1"),
])
def test_duplicate_module_identity(client: TestClient, name: str, code: str) -> None:
    original = _module_payload(name="Réseaux mobiles", code="RM1")
    assert client.post("/modules/", json=original).status_code == 201
    response = client.post("/modules/", json=_module_payload(name=name, code=code))
    assert response.status_code == 409
    assert len(client.get("/modules/").json()) == 1


def test_duplicate_module_rename(client: TestClient) -> None:
    first = client.post("/modules/", json=_module_payload()).json()
    url = f"/modules/{first['id']}"
    assert client.put(url, json={"name": "Algorithmes"}).status_code == 200
    other = _module_payload(name="Analyse", code="AN1")
    assert client.post("/modules/", json=other).status_code == 201
    assert client.put(url, json={"name": "ANALYSE"}).status_code == 409
    assert client.get(url).json()["name"] == "Algorithmes"


def test_duplicate_module_code_returns_409(client: TestClient) -> None:
    first = client.post("/modules/", json=_module_payload())
    second = client.post(
        "/modules/",
        json=_module_payload(name="Autre module"),
    )

    assert first.status_code == 201
    assert second.status_code == 409
    assert "déjà utilisé" in second.json()["detail"]


def test_updating_to_an_existing_code_returns_409(client: TestClient) -> None:
    first = client.post("/modules/", json=_module_payload())
    second = client.post(
        "/modules/",
        json=_module_payload(name="Autre module", code="ALGO-202"),
    )

    response = client.put(
        f"/modules/{second.json()['id']}",
        json={"code": "ALGO-101"},
    )

    assert first.status_code == 201
    assert second.status_code == 201
    assert response.status_code == 409


def test_invalid_module_data_returns_422(client: TestClient) -> None:
    invalid_coefficient = client.post(
        "/modules/",
        json=_module_payload(coefficient=0),
    )
    blank_name = client.post(
        "/modules/",
        json=_module_payload(name="   "),
    )
    null_name_update = client.put(
        "/modules/1",
        json={"name": None},
    )

    assert invalid_coefficient.status_code == 422
    assert blank_name.status_code == 422
    assert null_name_update.status_code == 422


def test_modules_are_included_in_openapi_with_tag(client: TestClient) -> None:
    response = client.get("/openapi.json")
    assert response.status_code == 200

    schema = response.json()
    assert "/modules/" in schema["paths"]
    assert "/modules/{module_id}" in schema["paths"]
    assert schema["paths"]["/modules/"]["get"]["tags"] == ["Modules"]
    assert schema["paths"]["/modules/"]["post"]["tags"] == ["Modules"]
