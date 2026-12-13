"""Tests d'intégration des routes des préférences étudiant."""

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
    """Utilise une base isolée pour les tests des préférences."""
    test_database = tmp_path / "preferences_test.db"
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


def _create_profile(client: TestClient) -> int:
    response = client.post(
        "/profile/",
        json={
            "full_name": "Grace Hopper",
            "email": "grace@example.com",
        },
    )
    assert response.status_code == 201
    return response.json()["id"]


def _preferences_payload(
    profile_id: int,
    *,
    theme: str = "system",
    notifications_enabled: bool = True,
    language: str = "fr",
) -> dict[str, int | str | bool]:
    return {
        "profile_id": profile_id,
        "theme": theme,
        "notifications_enabled": notifications_enabled,
        "language": language,
    }


def test_missing_profile_is_rejected(client: TestClient) -> None:
    response = client.post(
        "/preferences/",
        json=_preferences_payload(999),
    )

    assert response.status_code == 404
    assert response.json()["detail"] == "Le profil 999 est introuvable."
    assert client.get("/profile/").status_code == 404


def test_preferences_not_found_when_not_created(client: TestClient) -> None:
    _create_profile(client)

    response = client.get("/preferences/")

    assert response.status_code == 404
    assert response.json()["detail"] == "Aucune préférence étudiant n'a été créée."
    assert client.put("/preferences/", json={"theme": "dark"}).status_code == 404


def test_create_and_read_preferences(client: TestClient) -> None:
    profile_id = _create_profile(client)
    created = client.post(
        "/preferences/",
        json=_preferences_payload(profile_id),
    )

    assert created.status_code == 201
    assert created.json()["profile_id"] == profile_id
    assert created.json()["theme"] == "system"
    assert created.json()["notifications_enabled"] is True
    assert created.json()["language"] == "fr"
    assert created.json()["updated_at"]

    fetched = client.get("/preferences/")
    assert fetched.status_code == 200
    assert fetched.json() == created.json()


def test_preferences_creation_uses_model_defaults_when_omitted(
    client: TestClient,
) -> None:
    profile_id = _create_profile(client)

    response = client.post(
        "/preferences/",
        json={"profile_id": profile_id},
    )

    assert response.status_code == 201
    assert response.json()["theme"] == "system"
    assert response.json()["notifications_enabled"] is True
    assert response.json()["language"] == "fr"


def test_update_theme_and_language(client: TestClient) -> None:
    profile_id = _create_profile(client)
    created = client.post(
        "/preferences/",
        json=_preferences_payload(profile_id),
    )

    updated = client.put(
        "/preferences/",
        json={"theme": "dark", "language": "ar"},
    )

    assert created.status_code == 201
    assert updated.status_code == 200
    assert updated.json()["theme"] == "dark"
    assert updated.json()["language"] == "ar"
    assert updated.json()["notifications_enabled"] is True
    assert updated.json()["profile_id"] == profile_id


@pytest.mark.parametrize("theme", ["system", "light", "dark"])
def test_allowed_themes_are_accepted(
    client: TestClient,
    theme: str,
) -> None:
    profile_id = _create_profile(client)
    response = client.post(
        "/preferences/",
        json=_preferences_payload(profile_id, theme=theme),
    )

    assert response.status_code == 201
    assert response.json()["theme"] == theme


@pytest.mark.parametrize("language", ["fr", "en", "ar"])
def test_allowed_languages_are_accepted(
    client: TestClient,
    language: str,
) -> None:
    profile_id = _create_profile(client)
    response = client.post(
        "/preferences/",
        json=_preferences_payload(profile_id, language=language),
    )

    assert response.status_code == 201
    assert response.json()["language"] == language


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("theme", "blue"),
        ("language", "es"),
    ],
)
def test_disallowed_values_are_rejected(
    client: TestClient,
    field: str,
    value: str,
) -> None:
    profile_id = _create_profile(client)

    response = client.post(
        "/preferences/",
        json=_preferences_payload(profile_id, **{field: value}),
    )

    assert response.status_code == 422


def test_disallowed_update_values_are_rejected(client: TestClient) -> None:
    profile_id = _create_profile(client)
    client.post(
        "/preferences/",
        json=_preferences_payload(profile_id),
    )

    invalid_theme = client.put("/preferences/", json={"theme": "blue"})
    invalid_language = client.put("/preferences/", json={"language": "es"})

    assert invalid_theme.status_code == 422
    assert invalid_language.status_code == 422


def test_duplicate_preferences_are_rejected(client: TestClient) -> None:
    profile_id = _create_profile(client)
    first = client.post(
        "/preferences/",
        json=_preferences_payload(profile_id),
    )
    duplicate = client.post(
        "/preferences/",
        json=_preferences_payload(profile_id, theme="dark"),
    )

    assert first.status_code == 201
    assert duplicate.status_code == 409
    assert duplicate.json()["detail"] == (
        "Ce profil possède déjà des préférences."
    )


def test_preferences_routes_are_included_in_openapi(
    client: TestClient,
) -> None:
    response = client.get("/openapi.json")

    assert response.status_code == 200
    paths = response.json()["paths"]
    assert paths["/preferences/"]["get"]["tags"] == ["Preferences"]
    assert paths["/preferences/"]["post"]["tags"] == ["Preferences"]
    assert paths["/preferences/"]["put"]["tags"] == ["Preferences"]
