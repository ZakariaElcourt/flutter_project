"""Schémas Pydantic des ressources de l'API."""

from app.schemas.assessment import (
    AssessmentBase,
    AssessmentCreate,
    AssessmentResponse,
    AssessmentUpdate,
)
from app.schemas.ai import (
    AIInsightsResponse,
    AIStatusResponse,
    AITrainingResponse,
    DecisionTreeResponse,
    KMeansResponse,
    LinearRegressionPrediction,
)
from app.schemas.module import ModuleBase, ModuleCreate, ModuleResponse, ModuleUpdate
from app.schemas.recommendation import (
    RecommendationResponse,
    RecommendationSummary,
    RecommendationsResult,
)
from app.schemas.student_profile import (
    StudentProfileCreate,
    StudentProfileResponse,
    StudentProfileUpdate,
)
from app.schemas.study_session import (
    StudySessionCreate,
    StudySessionResponse,
    StudySessionUpdate,
)
from app.schemas.user_preferences import (
    UserPreferencesCreate,
    UserPreferencesResponse,
    UserPreferencesUpdate,
)

__all__ = [
    "AIInsightsResponse",
    "AIStatusResponse",
    "AITrainingResponse",
    "AssessmentBase",
    "AssessmentCreate",
    "AssessmentResponse",
    "AssessmentUpdate",
    "DecisionTreeResponse",
    "KMeansResponse",
    "LinearRegressionPrediction",
    "ModuleBase",
    "ModuleCreate",
    "ModuleResponse",
    "ModuleUpdate",
    "RecommendationResponse",
    "RecommendationSummary",
    "RecommendationsResult",
    "StudentProfileCreate",
    "StudentProfileResponse",
    "StudentProfileUpdate",
    "StudySessionCreate",
    "StudySessionResponse",
    "StudySessionUpdate",
    "UserPreferencesCreate",
    "UserPreferencesResponse",
    "UserPreferencesUpdate",
]
