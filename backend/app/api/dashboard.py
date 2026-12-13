"""Route de données consolidées du Dashboard."""

from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.dashboard import DashboardResponse
from app.services.dashboard_service import get_dashboard_data

router = APIRouter(prefix="/dashboard", tags=["Dashboard"])


@router.get("/", response_model=DashboardResponse)
def read_dashboard(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> DashboardResponse:
    """Retourne les statistiques, modules et évaluations récentes."""
    return get_dashboard_data(db, user.id)
