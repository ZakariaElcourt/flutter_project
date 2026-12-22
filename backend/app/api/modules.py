"""Routes REST de gestion des modules."""

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import Assessment, StudySession, User, Exam, Deck, Attempt
from app.schemas.module import ModuleCreate, ModuleResponse, ModuleUpdate
from app.services import module_service

router = APIRouter(prefix="/modules", tags=["Modules"])


class ModuleSummaryResponse(ModuleResponse):
    average: float | None


@router.get("/", response_model=list[ModuleSummaryResponse])
def read_modules(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> list[ModuleSummaryResponse]:
    """Retourne tous les modules."""
    return [
        ModuleSummaryResponse(
            **ModuleResponse.model_validate(module).model_dump(),
            average=round(average, 2) if average is not None else None,
        )
        for module, average in module_service.get_all_modules(db, user.id)
    ]


class ModuleDetailsResponse(ModuleSummaryResponse):
    assessment_count: int
    study_session_count: int
    revision_counts: dict[str, int]


@router.get("/{module_id}", response_model=ModuleDetailsResponse)
def read_module(
    module_id: int,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> ModuleDetailsResponse:
    """Retourne un module par son identifiant."""
    module = module_service.get_module_by_id(db, module_id, user.id)
    if module is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Module introuvable.",
        )
    assessment_count, average, study_session_count = db.execute(
        select(
            func.count(Assessment.id),
            func.avg(Assessment.score),
            select(func.count(StudySession.id))
            .where(StudySession.module_id == module.id, StudySession.user_id == user.id)
            .scalar_subquery(),
        ).where(Assessment.module_id == module.id, Assessment.user_id == user.id)
    ).one()
    return ModuleDetailsResponse(
        **ModuleResponse.model_validate(module).model_dump(),
        assessment_count=assessment_count,
        average=round(average, 2) if average is not None else None,
        study_session_count=study_session_count,
        revision_counts={
            "exams": db.query(Exam).filter_by(module_id=module.id, user_id=user.id).count(),
            "decks": db.query(Deck).filter_by(module_id=module.id, user_id=user.id).count(),
            "attempts": db.query(Attempt).join(Deck, Attempt.deck_id == Deck.id).filter(
                Deck.module_id == module.id, Deck.user_id == user.id, Attempt.user_id == user.id
            ).count(),
        },
    )


@router.post(
    "/",
    response_model=ModuleResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_module(
    module_data: ModuleCreate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> ModuleResponse:
    """Crée un module."""
    return module_service.create_module(db, module_data, user.id)


@router.put("/{module_id}", response_model=ModuleResponse)
def update_module(
    module_id: int,
    module_data: ModuleUpdate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> ModuleResponse:
    """Met à jour les champs fournis pour un module."""
    module = module_service.update_module(db, module_id, module_data, user.id)
    if module is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Module introuvable.",
        )
    return module


@router.delete(
    "/{module_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def delete_module(
    module_id: int,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> Response:
    """Supprime un module."""
    module = module_service.delete_module(db, module_id, user.id)
    if module is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Module introuvable.",
        )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
