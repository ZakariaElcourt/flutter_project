"""Schémas des statistiques pédagogiques calculées par les services."""

from datetime import date

from pydantic import BaseModel, Field


class AssessmentEvolutionPoint(BaseModel):
    """Évaluation utilisable dans un graphique chronologique."""

    id: int
    title: str
    assessment_date: date
    score: float
    module_id: int
    module_name: str
    study_duration: int = Field(
        description=(
            "Durée historique saisie avec l'évaluation; elle n'est pas incluse "
            "dans les totaux de révision."
        )
    )


class ModuleStatistics(BaseModel):
    """Indicateurs calculés pour un module."""

    id: int
    name: str
    code: str
    coefficient: float
    assessment_count: int
    study_session_count: int
    average: float | None
    evolution: float | None
    total_study_duration: int
    best_score: float | None
    lowest_score: float | None


class GeneralStatistics(BaseModel):
    """Indicateurs globaux calculés à partir des modules enregistrés."""

    total_modules: int
    total_assessments: int
    total_study_sessions: int
    overall_average: float | None
    total_study_duration: int
    study_hours: int
    study_minutes: int
    modules: list[ModuleStatistics]
    evolution: list[AssessmentEvolutionPoint]
