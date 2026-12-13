"""Schémas des recommandations pédagogiques explicables."""

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field

RecommendationPriority = Literal["HIGH", "MEDIUM", "LOW", "INFO"]
RecommendationCategory = Literal[
    "PERFORMANCE",
    "DECLINE",
    "PROGRESS",
    "INSUFFICIENT_DATA",
]


class RecommendationResponse(BaseModel):
    """Recommandation motivée par les résultats d'un module."""

    id: int
    module_name: str
    priority: RecommendationPriority
    category: RecommendationCategory
    title: str
    message: str
    reasons: list[str]
    reason_codes: list[str] = Field(default_factory=list)
    average: float | None
    trend: float | None
    generated_at: datetime


class RecommendationSummary(BaseModel):
    """Comptage des recommandations par priorité."""

    total_recommendations: int
    high_priority_count: int
    medium_priority_count: int
    low_priority_count: int
    info_count: int


class RecommendationsResult(BaseModel):
    """Résultat complet du moteur de recommandations."""

    recommendations: list[RecommendationResponse]
    summary: RecommendationSummary
