"""Routes publiques d'inscription et de connexion, et route utilisateur courant."""

from typing import Annotated
import time
from fastapi.security import HTTPAuthorizationCredentials
from app.core.security import _bearer_scheme, token_claims
from app.models.revocation import RevokedToken

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.security import create_access_token, get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.auth import (
    AccessTokenResponse,
    LoginRequest,
    RegistrationRequest,
    UserResponse,
)
from app.services.auth_service import (
    EmailAlreadyRegisteredError,
    authenticate_user,
    register_user,
)

router = APIRouter(prefix="/auth", tags=["Authentication"])


def _token_response(user: User) -> AccessTokenResponse:
    return AccessTokenResponse(
        access_token=create_access_token(user.id),
        expires_in=settings.jwt_access_token_expire_minutes * 60,
        user=user,
    )


@router.post(
    "/register",
    response_model=AccessTokenResponse,
    status_code=status.HTTP_201_CREATED,
)
def register(
    credentials: RegistrationRequest,
    db: Annotated[Session, Depends(get_db)],
) -> AccessTokenResponse:
    try:
        user = register_user(
            db,
            full_name=credentials.full_name,
            email=str(credentials.email),
            password=credentials.password,
        )
    except EmailAlreadyRegisteredError as exc:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cette adresse email est déjà utilisée.",
        ) from exc
    return _token_response(user)


@router.post("/login", response_model=AccessTokenResponse)
def login(
    credentials: LoginRequest,
    db: Annotated[Session, Depends(get_db)],
) -> AccessTokenResponse:
    user = authenticate_user(
        db,
        email=str(credentials.email),
        password=credentials.password,
    )
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email ou mot de passe invalide.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Ce compte est désactivé.",
        )
    return _token_response(user)


@router.get("/me", response_model=UserResponse)
def read_current_user(
    user: Annotated[User, Depends(get_current_user)],
) -> UserResponse:
    return user


@router.post("/logout", status_code=204)
def logout(
    user: Annotated[User, Depends(get_current_user)],
    credentials: Annotated[HTTPAuthorizationCredentials, Depends(_bearer_scheme)],
    db: Annotated[Session, Depends(get_db)],
):
    claims = token_claims(credentials.credentials)
    db.query(RevokedToken).filter(RevokedToken.expires <= int(time.time())).delete()
    db.merge(RevokedToken(token_id=claims["jti"], expires=claims["exp"]))
    db.commit()
