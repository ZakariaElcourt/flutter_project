"""Hachage des mots de passe et dépendance de validation Bearer JWT."""

from typing import Annotated

import jwt
from uuid import uuid4
from app.models.revocation import RevokedToken
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pwdlib import PasswordHash
from sqlalchemy.orm import Session

from app.core.config import settings
from app.database.connection import get_db
from app.models import User

password_hash = PasswordHash.recommended()
_bearer_scheme = HTTPBearer(auto_error=False)
_dummy_password_hash = password_hash.hash("invalid-login-timing-only")


def hash_password(password: str) -> str:
    return password_hash.hash(password)


def verify_password(password: str, hashed_password: str) -> bool:
    return password_hash.verify(password, hashed_password)


def create_access_token(user_id: int) -> str:
    from datetime import datetime, timedelta, timezone

    now = datetime.now(timezone.utc)
    expires_at = now + timedelta(
        minutes=settings.jwt_access_token_expire_minutes,
    )
    return jwt.encode(
        {
            "sub": str(user_id),
            "iat": now,
            "jti": uuid4().hex,
            "exp": expires_at,
            "type": "access",
        },
        settings.jwt_secret_key,
        algorithm="HS256",
    )


def _unauthorized() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Identifiants d'authentification invalides.",
        headers={"WWW-Authenticate": "Bearer"},
    )


def token_claims(token: str) -> dict:
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret_key,
            algorithms=["HS256"],
            options={"require": ["sub", "iat", "exp", "type"]},
        )
        if payload.get("type") != "access":
            raise _unauthorized()
        if not payload.get("jti"):
            raise _unauthorized()
        int(payload["sub"])
        return payload
    except (jwt.PyJWTError, TypeError, ValueError) as exc:
        raise _unauthorized() from exc


def verify_token(token: str) -> int:
    return int(token_claims(token)["sub"])


def get_current_user(
    credentials: Annotated[
        HTTPAuthorizationCredentials | None,
        Depends(_bearer_scheme),
    ],
    db: Annotated[Session, Depends(get_db)],
) -> User:
    """Valide le JWT Bearer et retourne le compte actif correspondant."""
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise _unauthorized()

    claims = token_claims(credentials.credentials)
    if db.get(RevokedToken, claims["jti"]):
        raise _unauthorized()
    user_id = int(claims["sub"])
    user = db.get(User, user_id)
    if user is None:
        raise _unauthorized()
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Ce compte est désactivé.",
        )
    return user


def verify_login_password(password: str, hashed_password: str | None) -> bool:
    """Vérifie aussi un hash factice si l'adresse n'existe pas."""
    return password_hash.verify(
        password,
        hashed_password or _dummy_password_hash,
    )
