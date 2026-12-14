"""Tests de validation des origines CORS selon l'environnement."""

import pytest
from fastapi.testclient import TestClient

from app.core.config import Settings
from app.core.config import settings as app_settings
from app.main import app


def test_production_requires_explicit_https_origins_and_disables_regex(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("APP_ENV", "production")
    monkeypatch.setenv("CORS_ORIGINS", "https://dashboard.example.com")
    monkeypatch.delenv("CORS_ORIGIN_REGEX", raising=False)

    settings = Settings.from_environment()

    assert settings.environment == "production"
    assert settings.cors_origins == ("https://dashboard.example.com",)
    assert settings.cors_origin_regex is None


@pytest.mark.parametrize(
    ("origins", "regex"),
    [
        ("", None),
        ("*", None),
        ("http://dashboard.example.com", None),
        ("https://dashboard.example.com", ".*"),
    ],
)
def test_production_rejects_permissive_or_insecure_cors(
    monkeypatch: pytest.MonkeyPatch,
    origins: str,
    regex: str | None,
) -> None:
    monkeypatch.setenv("APP_ENV", "production")
    monkeypatch.setenv("CORS_ORIGINS", origins)
    if regex is None:
        monkeypatch.delenv("CORS_ORIGIN_REGEX", raising=False)
    else:
        monkeypatch.setenv("CORS_ORIGIN_REGEX", regex)

    with pytest.raises(ValueError):
        Settings.from_environment()


def test_development_defaults_to_local_flutter_origins(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("APP_ENV", "development")
    monkeypatch.delenv("CORS_ORIGINS", raising=False)
    monkeypatch.delenv("CORS_ORIGIN_REGEX", raising=False)

    settings = Settings.from_environment()

    assert settings.cors_origin_regex == (
        r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"
    )
    assert all(
        origin.startswith("http://localhost")
        for origin in settings.cors_origins[:-1]
    )


def test_cors_middleware_allows_configured_origin_without_credentials() -> None:
    allowed_origin = (
        app_settings.cors_origins[0]
        if app_settings.cors_origins
        else "http://localhost:5173"
    )
    if not app_settings.cors_origins and app_settings.cors_origin_regex is None:
        pytest.skip("Aucune origine CORS de développement n'est configurée.")
    response = TestClient(app).options(
        "/health",
        headers={
            "Origin": allowed_origin,
            "Access-Control-Request-Method": "GET",
            "Access-Control-Request-Headers": "content-type",
        },
    )

    assert response.status_code == 200
    assert response.headers["access-control-allow-origin"] == allowed_origin
    assert "access-control-allow-credentials" not in response.headers


@pytest.mark.parametrize("method", ["PATCH", "PUT"])
def test_conversation_rename_preflight_respects_allowed_origins(method: str) -> None:
    origin = app_settings.cors_origins[0] if app_settings.cors_origins else "http://localhost:5173"
    path = "/chat/conversations/1"
    headers = {
        "Access-Control-Request-Method": method,
        "Access-Control-Request-Headers": "authorization,content-type",
    }
    client = TestClient(app)
    allowed = client.options(path, headers={**headers, "Origin": origin})
    assert allowed.status_code == 200
    assert allowed.headers["access-control-allow-origin"] == origin
    assert method in allowed.headers["access-control-allow-methods"].split(", ")
    assert "access-control-allow-credentials" not in allowed.headers

    denied = client.options(path, headers={**headers, "Origin": "https://untrusted.invalid"})
    assert denied.status_code == 400
    assert "access-control-allow-origin" not in denied.headers
