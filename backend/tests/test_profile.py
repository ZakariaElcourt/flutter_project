"""Tests d'intégration des routes du profil étudiant."""

import base64
from collections.abc import Iterator
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import URL, create_engine, select
from sqlalchemy.orm import Session, sessionmaker

from app.api.profile import MAX_AVATAR_BYTES
from app.core.config import settings
from app.database.base import Base
from app.database.connection import get_db
from app.main import app
from app.models import StudentProfile
from tests.auth_test_utils import authenticated_headers


@pytest.fixture
def profile_session_factory(tmp_path: Path) -> Iterator[sessionmaker]:
    """Utilise une base isolée pour les tests du profil."""
    test_database = tmp_path / "profile_test.db"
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

    try:
        yield test_session_factory
    finally:
        test_engine.dispose()


@pytest.fixture
def client(profile_session_factory: sessionmaker) -> Iterator[TestClient]:
    test_session_factory = profile_session_factory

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


def _profile_payload() -> dict[str, str]:
    return {
        "full_name": "Ada Lovelace",
        "email": "ada@example.com",
        "student_code": "STU-001",
        "filiere": "Informatique",
        "academic_year": "2026-2027",
        "avatar_url": "https://example.com/avatar.png",
    }


def test_missing_profile_returns_not_found_without_creating_data(
    client: TestClient,
) -> None:
    response = client.get("/profile/")

    assert response.status_code == 404
    assert response.json()["detail"] == "Aucun profil étudiant n'a été créé."


def test_create_and_read_student_profile(client: TestClient) -> None:
    created = client.post("/profile/", json=_profile_payload())

    assert created.status_code == 201
    assert created.json()["full_name"] == "Ada Lovelace"
    assert created.json()["email"] == "ada@example.com"
    assert created.json()["student_code"] == "STU-001"
    assert created.json()["id"] == 1
    assert created.json()["created_at"]
    assert created.json()["updated_at"]

    fetched = client.get("/profile/")
    assert fetched.status_code == 200
    assert fetched.json() == created.json()


def test_update_student_profile(client: TestClient) -> None:
    created = client.post("/profile/", json=_profile_payload())

    updated = client.put(
        "/profile/",
        json={"full_name": "Ada Byron", "filiere": "Mathématiques"},
    )

    assert created.status_code == 201
    assert updated.status_code == 200
    assert updated.json()["full_name"] == "Ada Byron"
    assert updated.json()["email"] == "ada@example.com"
    assert updated.json()["filiere"] == "Mathématiques"


def test_invalid_email_is_rejected(client: TestClient) -> None:
    response = client.post(
        "/profile/",
        json={**_profile_payload(), "email": "not-an-email"},
    )

    assert response.status_code == 422


def test_second_profile_is_rejected(client: TestClient) -> None:
    first = client.post("/profile/", json=_profile_payload())
    second = client.post(
        "/profile/",
        json={
            **_profile_payload(),
            "email": "second@example.com",
        },
    )

    assert first.status_code == 201
    assert second.status_code == 409
    assert second.json()["detail"] == "Un profil étudiant existe déjà pour ce compte."


def test_profile_routes_are_included_in_openapi(client: TestClient) -> None:
    response = client.get("/openapi.json")

    assert response.status_code == 200
    paths = response.json()["paths"]
    assert paths["/profile/"]["get"]["tags"] == ["Profile"]
    assert paths["/profile/"]["post"]["tags"] == ["Profile"]
    assert paths["/profile/"]["put"]["tags"] == ["Profile"]
    assert paths["/profile/avatar"]["post"]["tags"] == ["Profile"]


_PNG_BYTES = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGBg"
    "AAAABQABDQottAAAAABJRU5ErkJggg=="
)
_JPEG_BYTES = b"\xff\xd8\xff\xe0\x00\x10JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00\xff\xd9"


def test_upload_avatar_accepts_png_and_serves_it(client: TestClient) -> None:
    client.post("/profile/", json=_profile_payload())

    response = client.post(
        "/profile/avatar",
        files={"file": ("photo.png", _PNG_BYTES, "image/png")},
    )

    assert response.status_code == 200
    avatar_url = response.json()["avatar_url"]
    assert avatar_url.startswith("/uploads/avatars/")
    assert avatar_url.endswith(".png")

    served = client.get(avatar_url)
    assert served.status_code == 200
    assert served.content == _PNG_BYTES

    stored = settings.uploads_dir / avatar_url.removeprefix("/uploads/")
    assert stored.read_bytes() == _PNG_BYTES


def test_upload_avatar_accepts_jpeg(client: TestClient) -> None:
    client.post("/profile/", json=_profile_payload())

    response = client.post(
        "/profile/avatar",
        files={"file": ("photo.jpeg", _JPEG_BYTES, "image/jpeg")},
    )

    assert response.status_code == 200
    assert response.json()["avatar_url"].endswith(".jpeg")


def test_upload_avatar_rejects_other_formats(client: TestClient) -> None:
    client.post("/profile/", json=_profile_payload())

    response = client.post(
        "/profile/avatar",
        files={"file": ("photo.gif", b"GIF89a fake image", "image/gif")},
    )

    assert response.status_code == 415
    assert "PNG ou JPEG" in response.json()["detail"]


def test_upload_avatar_rejects_oversized_file(client: TestClient) -> None:
    client.post("/profile/", json=_profile_payload())
    oversized = b"\x89PNG\r\n\x1a\n" + b"0" * MAX_AVATAR_BYTES

    response = client.post(
        "/profile/avatar",
        files={"file": ("huge.png", oversized, "image/png")},
    )

    assert response.status_code == 413


def test_upload_avatar_requires_an_existing_profile(client: TestClient) -> None:
    response = client.post(
        "/profile/avatar",
        files={"file": ("photo.png", _PNG_BYTES, "image/png")},
    )

    assert response.status_code == 404


def test_upload_avatar_replaces_and_deletes_previous_file(
    client: TestClient,
) -> None:
    client.post("/profile/", json=_profile_payload())
    first = client.post(
        "/profile/avatar",
        files={"file": ("first.png", _PNG_BYTES, "image/png")},
    ).json()["avatar_url"]
    second = client.post(
        "/profile/avatar",
        files={"file": ("second.png", _PNG_BYTES, "image/png")},
    ).json()["avatar_url"]

    assert first != second
    assert not (settings.uploads_dir / first.removeprefix("/uploads/")).exists()
    assert (settings.uploads_dir / second.removeprefix("/uploads/")).exists()


def test_clearing_avatar_removes_the_stored_file(client: TestClient) -> None:
    client.post("/profile/", json=_profile_payload())
    avatar_url = client.post(
        "/profile/avatar",
        files={"file": ("photo.png", _PNG_BYTES, "image/png")},
    ).json()["avatar_url"]

    cleared = client.put("/profile/", json={"avatar_url": None})

    assert cleared.status_code == 200
    assert cleared.json()["avatar_url"] is None
    assert not (settings.uploads_dir / avatar_url.removeprefix("/uploads/")).exists()



def test_only_upload_can_set_a_new_managed_avatar(
    client: TestClient, profile_session_factory: sessionmaker
) -> None:
    assert client.post("/profile/", json=_profile_payload()).status_code == 201
    url = client.post(
        "/profile/avatar", files={"file": ("owner.png", _PNG_BYTES, "image/png")}
    ).json()["avatar_url"]
    assert client.get(url, headers={"Authorization": ""}).status_code == 401
    unchanged = client.put("/profile/", json={"full_name": "Ada", "avatar_url": url})
    assert unchanged.status_code == 200
    assert unchanged.json()["avatar_url"] == url

    other = authenticated_headers(profile_session_factory, email="other@example.test")
    other_profile = {**_profile_payload(), "email": "other@example.com"}
    assert client.post(
        "/profile/", json={**other_profile, "avatar_url": url}, headers=other
    ).status_code == 422
    assert client.post("/profile/", json=other_profile, headers=other).status_code == 201
    assert client.get(url, headers=other).status_code == 404
    assert client.put("/profile/", json={"avatar_url": url}, headers=other).status_code == 422
    assert client.get("/profile/", headers=other).json()["avatar_url"] == other_profile["avatar_url"]
    assert client.get(url).content == _PNG_BYTES


@pytest.mark.parametrize("replace", [False, True])
def test_cleanup_keeps_an_avatar_owned_by_another_account(
    client: TestClient, profile_session_factory: sessionmaker, replace: bool
) -> None:
    assert client.post("/profile/", json=_profile_payload()).status_code == 201
    owner_url = client.post(
        "/profile/avatar", files={"file": ("owner.png", _PNG_BYTES, "image/png")}
    ).json()["avatar_url"]

    other = authenticated_headers(profile_session_factory, email="other@example.test")
    other_profile = {**_profile_payload(), "email": "other@example.com"}
    assert client.post("/profile/", json=other_profile, headers=other).status_code == 201
    # Simule une ancienne référence incorrecte, jamais acceptée par l'API actuelle.
    with profile_session_factory() as db:
        legacy = db.scalar(
            select(StudentProfile).where(StudentProfile.email == other_profile["email"])
        )
        assert legacy is not None
        legacy.avatar_url = owner_url
        db.commit()

    if replace:
        changed = client.post(
            "/profile/avatar",
            files={"file": ("new.jpeg", _JPEG_BYTES, "image/jpeg")},
            headers=other,
        )
        assert changed.status_code == 200
        assert changed.json()["avatar_url"] != owner_url
        assert client.get(changed.json()["avatar_url"], headers=other).content == _JPEG_BYTES
    else:
        changed = client.put("/profile/", json={"avatar_url": None}, headers=other)
        assert changed.status_code == 200
        assert changed.json()["avatar_url"] is None

    assert client.get("/profile/").json()["avatar_url"] == owner_url
    assert client.get(owner_url).content == _PNG_BYTES


def test_replacing_with_an_external_avatar_cleans_only_the_owned_file(
    client: TestClient,
) -> None:
    assert client.post("/profile/", json=_profile_payload()).status_code == 201
    first = client.post(
        "/profile/avatar", files={"file": ("owner.png", _PNG_BYTES, "image/png")}
    ).json()["avatar_url"]
    changed = client.put("/profile/", json={"avatar_url": _profile_payload()["avatar_url"]})
    assert changed.status_code == 200
    assert changed.json()["avatar_url"] == _profile_payload()["avatar_url"]
    assert client.get(first).status_code == 404


def test_logout_invalidates_bearer(client, profile_session_factory):
    from app.core.security import create_access_token
    from app.models import User
    with profile_session_factory() as db:
        another_session = {"Authorization": "Bearer " + create_access_token(db.query(User).one().id)}
    assert client.get("/dashboard/").status_code == 200
    assert client.post("/auth/logout").status_code == 204
    assert client.get("/dashboard/").status_code == 401
    assert client.get("/dashboard/", headers=another_session).status_code == 200
