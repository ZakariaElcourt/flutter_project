"""Routes REST de gestion des séances de révision."""

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.study_session import (
    StudySessionCreate,
    StudySessionResponse,
    StudySessionUpdate,
)
from app.services import study_session_service

router = APIRouter(prefix="/study-sessions", tags=["Study Sessions"])


@router.get("/", response_model=list[StudySessionResponse])
def read_study_sessions(
    user: Annotated[User, Depends(get_current_user)],
    module_id: int | None = Query(default=None, gt=0),
    db: Session = Depends(get_db),
) -> list[StudySessionResponse]:
    """Retourne les séances, avec un filtre facultatif par module."""
    return study_session_service.get_all_study_sessions(
        db,
        user.id,
        module_id=module_id,
    )


@router.get("/{session_id}", response_model=StudySessionResponse)
def read_study_session(
    session_id: int,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> StudySessionResponse:
    """Retourne une séance par son identifiant."""
    study_session = study_session_service.get_study_session_by_id(
        db,
        session_id,
        user.id,
    )
    if study_session is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Séance de révision introuvable.",
        )
    return study_session


@router.post(
    "/",
    response_model=StudySessionResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_study_session(
    session_data: StudySessionCreate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> StudySessionResponse:
    """Crée une séance pour un module existant."""
    return study_session_service.create_study_session(
        db,
        session_data,
        user.id,
    )


@router.put("/{session_id}", response_model=StudySessionResponse)
def update_study_session(
    session_id: int,
    session_data: StudySessionUpdate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> StudySessionResponse:
    """Met à jour les champs fournis d'une séance."""
    try:
        study_session = study_session_service.update_study_session(
            db,
            session_id,
            session_data,
            user.id,
        )
    except study_session_service.LinkedStudySessionFieldsError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=str(exc),
        ) from exc
    if study_session is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Séance de révision introuvable.",
        )
    return study_session


@router.delete(
    "/{session_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def delete_study_session(
    session_id: int,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> Response:
    """Supprime une séance existante."""
    study_session = study_session_service.delete_study_session(
        db,
        session_id,
        user.id,
    )
    if study_session is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Séance de révision introuvable.",
        )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
