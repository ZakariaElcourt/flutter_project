"""Routes REST de gestion des préférences étudiant."""

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.user_preferences import (
    UserPreferencesCreate,
    UserPreferencesResponse,
    UserPreferencesUpdate,
)
from app.services import user_preferences_service

router = APIRouter(prefix="/preferences", tags=["Preferences"])


@router.get("/", response_model=UserPreferencesResponse)
def read_preferences(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> UserPreferencesResponse:
    """Retourne les préférences ou 404 si elles n'existent pas."""
    preferences = user_preferences_service.get_user_preferences(db, user.id)
    if preferences is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Aucune préférence étudiant n'a été créée.",
        )
    return preferences


@router.post(
    "/",
    response_model=UserPreferencesResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_preferences(
    preferences_data: UserPreferencesCreate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> UserPreferencesResponse:
    """Crée les préférences d'un profil existant."""
    return user_preferences_service.create_user_preferences(
        db,
        preferences_data,
        user.id,
    )


@router.put("/", response_model=UserPreferencesResponse)
def update_preferences(
    preferences_data: UserPreferencesUpdate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> UserPreferencesResponse:
    """Met à jour les préférences existantes."""
    preferences = user_preferences_service.update_user_preferences(
        db,
        preferences_data,
        user.id,
    )
    if preferences is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Aucune préférence étudiant n'a été créée.",
        )
    return preferences
