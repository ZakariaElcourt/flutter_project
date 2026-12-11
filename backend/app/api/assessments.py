"""Routes REST de gestion des évaluations."""

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.assessment import (
    AssessmentCreate,
    AssessmentResponse,
    AssessmentUpdate,
)
from app.services import assessment_service

router = APIRouter(prefix="/assessments", tags=["Assessments"])


@router.get("/", response_model=list[AssessmentResponse])
def read_assessments(
    user: Annotated[User, Depends(get_current_user)],
    module_id: int | None = Query(default=None, gt=0),
    db: Session = Depends(get_db),
) -> list[AssessmentResponse]:
    """Retourne les évaluations, avec un filtre facultatif par module."""
    return assessment_service.get_all_assessments(
        db,
        user.id,
        module_id=module_id,
    )


@router.get("/{assessment_id}", response_model=AssessmentResponse)
def read_assessment(
    assessment_id: int,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> AssessmentResponse:
    """Retourne une évaluation par son identifiant."""
    assessment = assessment_service.get_assessment_by_id(
        db,
        assessment_id,
        user.id,
    )
    if assessment is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Évaluation introuvable.",
        )
    return assessment


@router.post(
    "/",
    response_model=AssessmentResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_assessment(
    assessment_data: AssessmentCreate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> AssessmentResponse:
    """Crée une évaluation pour un module existant."""
    return assessment_service.create_assessment(
        db,
        assessment_data,
        user.id,
    )


@router.put("/{assessment_id}", response_model=AssessmentResponse)
def update_assessment(
    assessment_id: int,
    assessment_data: AssessmentUpdate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> AssessmentResponse:
    """Met à jour les champs fournis d'une évaluation."""
    assessment = assessment_service.update_assessment(
        db,
        assessment_id,
        assessment_data,
        user.id,
    )
    if assessment is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Évaluation introuvable.",
        )
    return assessment


@router.delete(
    "/{assessment_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def delete_assessment(
    assessment_id: int,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> Response:
    """Supprime une évaluation."""
    assessment = assessment_service.delete_assessment(
        db,
        assessment_id,
        user.id,
    )
    if assessment is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Évaluation introuvable.",
        )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
