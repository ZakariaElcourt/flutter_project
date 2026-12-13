"""Paramètres centralisés du backend."""

import os
import re
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlsplit

from dotenv import load_dotenv

BACKEND_DIR = Path(__file__).resolve().parents[2]
load_dotenv(BACKEND_DIR / ".env")


def _resolve_path(value: str) -> Path:
    path = Path(value).expanduser()
    if not path.is_absolute():
        path = BACKEND_DIR / path
    return path.resolve()


def _resolve_database_path(value: str) -> Path:
    return _resolve_path(value)


def _parse_origins(value: str) -> tuple[str, ...]:
    origins = tuple(origin.strip() for origin in value.split(",") if origin.strip())
    for origin in origins:
        if origin == "*" or "*" in origin:
            raise ValueError("CORS_ORIGINS ne peut pas contenir de wildcard.")
        try:
            parsed = urlsplit(origin)
            hostname = parsed.hostname
            port = parsed.port
        except ValueError as exc:
            raise ValueError(f"Origine CORS invalide: {origin!r}.") from exc
        if (
            parsed.scheme not in {"http", "https"}
            or not parsed.netloc
            or hostname is None
            or parsed.path
            or parsed.query
            or parsed.fragment
            or parsed.username is not None
            or parsed.password is not None
            or (port is not None and not 1 <= port <= 65535)
        ):
            raise ValueError(f"Origine CORS invalide: {origin!r}.")
    return origins


@dataclass(frozen=True)
class Settings:
    environment: str
    app_title: str
    app_description: str
    app_version: str
    database_path: Path
    uploads_dir: Path
    cors_origins: tuple[str, ...]
    cors_origin_regex: str | None
    jwt_secret_key: str
    jwt_access_token_expire_minutes: int

    @classmethod
    def from_environment(cls) -> "Settings":
        environment = os.getenv("APP_ENV", "development").strip().lower()
        if environment not in {"development", "test", "production"}:
            raise ValueError(
                "APP_ENV doit être development, test ou production."
            )

        jwt_secret_key = os.getenv("JWT_SECRET_KEY", "")
        if len(jwt_secret_key) < 32:
            raise ValueError(
                "JWT_SECRET_KEY doit être défini et contenir au moins 32 caractères."
            )
        try:
            jwt_access_token_expire_minutes = int(
                os.getenv("JWT_ACCESS_TOKEN_EXPIRE_MINUTES", "30")
            )
        except ValueError as exc:
            raise ValueError(
                "JWT_ACCESS_TOKEN_EXPIRE_MINUTES doit être un entier positif."
            ) from exc
        if jwt_access_token_expire_minutes < 1:
            raise ValueError(
                "JWT_ACCESS_TOKEN_EXPIRE_MINUTES doit être un entier positif."
            )

        origins_value = os.getenv("CORS_ORIGINS")
        regex_value = os.getenv("CORS_ORIGIN_REGEX")
        if environment == "production":
            if not origins_value or not origins_value.strip():
                raise ValueError(
                    "CORS_ORIGINS doit définir des origines explicites en production."
                )
            if regex_value and regex_value.strip():
                raise ValueError(
                    "CORS_ORIGIN_REGEX est interdit en production; "
                    "utilisez des origines HTTPS explicites."
                )
            cors_origins = _parse_origins(origins_value)
            if not cors_origins:
                raise ValueError(
                    "CORS_ORIGINS doit contenir au moins une origine en production."
                )
            for origin in cors_origins:
                parsed = urlsplit(origin)
                if (
                    parsed.scheme != "https"
                    or parsed.hostname in {"localhost", "127.0.0.1", "::1"}
                ):
                    raise ValueError(
                        "Les origines CORS de production doivent être des "
                        "origines HTTPS publiques explicites."
                    )
            cors_origin_regex = None
        else:
            if origins_value is None:
                origins_value = (
                    "http://localhost:3000,http://localhost:5173,"
                    "http://localhost:8080,http://127.0.0.1:8000"
                )
            cors_origins = _parse_origins(origins_value)
            cors_origin_regex = (
                regex_value.strip()
                if regex_value is not None and regex_value.strip()
                else (
                    None
                    if regex_value is not None
                    else r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"
                )
            )
            if cors_origin_regex is not None:
                try:
                    re.compile(cors_origin_regex)
                except re.error as exc:
                    raise ValueError("CORS_ORIGIN_REGEX invalide.") from exc

        return cls(
            environment=environment,
            app_title=os.getenv("APP_TITLE", "AI Learning Dashboard API"),
            app_description=os.getenv(
                "APP_DESCRIPTION",
                "API backend pour le suivi des modules et des résultats "
                "d'apprentissage.",
            ),
            app_version=os.getenv("APP_VERSION", "1.0.0"),
            database_path=_resolve_database_path(
                os.getenv("DATABASE_PATH", "learning.db")
            ),
            uploads_dir=_resolve_path(os.getenv("UPLOADS_DIR", "uploads")),
            cors_origins=cors_origins,
            cors_origin_regex=cors_origin_regex,
            jwt_secret_key=jwt_secret_key,
            jwt_access_token_expire_minutes=jwt_access_token_expire_minutes,
        )


settings = Settings.from_environment()
