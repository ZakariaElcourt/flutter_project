"""Routes d'entraînement et d'inférence des modèles ML."""

from typing import Annotated

from fastapi import APIRouter, Depends, Path, Query
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.ml.prediction.ml_service import (
    get_ai_insights,
    get_ai_status,
    get_decision_tree_predictions,
    get_module_clusters,
    predict_module_score,
    train_models,
)
from app.schemas.ai import (
    AIInsightsResponse,
    AIStatusResponse,
    AITrainingResponse,
    DecisionTreeResponse,
    KMeansResponse,
    LinearRegressionPrediction,
)

router = APIRouter(prefix="/ai", tags=["AI"])


@router.post("/train", response_model=AITrainingResponse)
def train_ai_models(
    user: Annotated[User, Depends(get_current_user)],
    n_clusters: int = Query(default=3, ge=2),
    db: Session = Depends(get_db),
) -> AITrainingResponse:
    """Entraîne uniquement les modèles pour lesquels les données suffisent."""
    return train_models(db, user.id, n_clusters=n_clusters)


@router.get("/status", response_model=AIStatusResponse)
def read_ai_status(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> AIStatusResponse:
    """Retourne l'état des modèles et des groupes actuels du compte."""
    return get_ai_status(db, user.id)


@router.get("/decision-tree", response_model=DecisionTreeResponse)
def read_decision_tree_predictions(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> DecisionTreeResponse:
    """Classe les modules évalués si un modèle est disponible."""
    return get_decision_tree_predictions(db, user.id)


@router.get("/predict/{module_id}", response_model=LinearRegressionPrediction)
def predict_next_module_score(
    user: Annotated[User, Depends(get_current_user)],
    module_id: int = Path(gt=0),
    db: Session = Depends(get_db),
) -> LinearRegressionPrediction:
    """Estime la prochaine note lorsque modèle et historique suffisent."""
    return predict_module_score(db, module_id, user.id)


@router.get("/clusters", response_model=KMeansResponse)
def read_module_clusters(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> KMeansResponse:
    """Retourne les profils de clusters interprétés par centroïde."""
    return get_module_clusters(db, user.id)


@router.get("/insights", response_model=AIInsightsResponse)
def read_ai_insights(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> AIInsightsResponse:
    """Synthétise les résultats disponibles et les limites des modèles."""
    return get_ai_insights(db, user.id)
