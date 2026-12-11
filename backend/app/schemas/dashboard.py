"""Schémas de réponse de l'API Dashboard."""

from datetime import date

from pydantic import BaseModel, Field

from app.schemas.statistics import AssessmentEvolutionPoint


class DashboardModuleStatistics(BaseModel):
    """Indicateurs synthétiques d'un module sur le Dashboard."""

    id: int
    name: str
    code: str
    coefficient: float
    assessment_count: int
    study_session_count: int
    average: float | None
    trend: float | None
    study_duration: int = Field(
        description="Durée totale des séances de révision enregistrées pour ce module."
    )
    best_score: float | None
    lowest_score: float | None


class DashboardRecentAssessment(BaseModel):
    """Évaluation récente accompagnée du nom de son module."""

    id: int
    title: str
    module_id: int
    module_name: str
    score: float
    assessment_date: date
    study_duration: int = Field(
        description=(
            "Champ historique de l'évaluation; il n'est pas inclus dans le "
            "temps total de révision."
        )
    )


class DashboardRecentSession(BaseModel):
    id: int
    title: str
    module_name: str
    session_date: date
    duration_minutes: int


class DashboardResponse(BaseModel):
    """Données nécessaires à l'affichage du Dashboard."""

    total_modules: int
    total_assessments: int
    total_study_sessions: int
    overall_average: float | None
    total_study_minutes: int
    total_study_hours: float
    total_study_time: str
    modules: list[DashboardModuleStatistics]
    recent_assessments: list[DashboardRecentAssessment]
    recent_study_sessions: list[DashboardRecentSession] = Field(default_factory=list)
    grade_evolution: list[AssessmentEvolutionPoint]
