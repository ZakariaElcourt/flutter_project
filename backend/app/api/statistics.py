"""Routes de statistiques pédagogiques filtrables."""

from datetime import date
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Path, Query, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.statistics import GeneralStatistics, ModuleStatistics
from app.services.statistics_service import (
    get_module_statistics_by_id,
    get_modules_statistics,
    get_statistics,
)

router = APIRouter(prefix="/statistics", tags=["Statistics"])


@router.get("/", response_model=GeneralStatistics)
def read_statistics(
    user: Annotated[User, Depends(get_current_user)],
    module_id: int | None = Query(default=None, gt=0),
    start_date: date | None = None,
    end_date: date | None = None,
    db: Session = Depends(get_db),
) -> GeneralStatistics:
    """Retourne les indicateurs filtrés par module et/ou période."""
    return get_statistics(
        db,
        user_id=user.id,
        module_id=module_id,
        start_date=start_date,
        end_date=end_date,
    )


@router.get("/modules", response_model=list[ModuleStatistics])
def read_modules_statistics(
    user: Annotated[User, Depends(get_current_user)],
    start_date: date | None = None,
    end_date: date | None = None,
    db: Session = Depends(get_db),
) -> list[ModuleStatistics]:
    """Retourne les statistiques individuelles des modules."""
    return get_modules_statistics(
        db,
        user_id=user.id,
        start_date=start_date,
        end_date=end_date,
    )


@router.get("/modules/{module_id}", response_model=ModuleStatistics)
def read_module_statistics(
    user: Annotated[User, Depends(get_current_user)],
    module_id: int = Path(gt=0),
    start_date: date | None = None,
    end_date: date | None = None,
    db: Session = Depends(get_db),
) -> ModuleStatistics:
    """Retourne les statistiques d'un module précis."""
    statistics = get_module_statistics_by_id(
        db,
        module_id,
        user_id=user.id,
        start_date=start_date,
        end_date=end_date,
    )
    if statistics is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Module introuvable.",
        )
    return statistics
