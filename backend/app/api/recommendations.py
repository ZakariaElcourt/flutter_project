"""Routes de recommandations pédagogiques."""

from datetime import date
from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.recommendation import RecommendationsResult
from app.services.recommendation_service import generate_recommendations

router = APIRouter(prefix="/recommendations", tags=["Recommendations"])


@router.get("/", response_model=RecommendationsResult)
def read_recommendations(
    user: Annotated[User, Depends(get_current_user)],
    module_id: int | None = Query(default=None, gt=0),
    start_date: date | None = None,
    end_date: date | None = None,
    db: Session = Depends(get_db),
) -> RecommendationsResult:
    """Retourne les recommandations et leur résumé, éventuellement filtrés."""
    return generate_recommendations(
        db, user.id, module_id=module_id, start_date=start_date, end_date=end_date
    )


@router.get("/{module_id}", response_model=RecommendationsResult)
def read_module_recommendations(
    module_id: int,
    user: Annotated[User, Depends(get_current_user)],
    start_date: date | None = None,
    end_date: date | None = None,
    db: Session = Depends(get_db),
) -> RecommendationsResult:
    """Retourne les recommandations d'un module existant."""
    return generate_recommendations(
        db, user.id, module_id=module_id, start_date=start_date, end_date=end_date
    )
