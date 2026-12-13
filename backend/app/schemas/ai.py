"""Schémas de réponse pour l'entraînement et les prédictions ML."""

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field

PedagogicalPriority = Literal["HIGH", "MEDIUM", "LOW"]
ClusterReason = Literal["no_grades", "insufficient_modules", "insufficient_variety"]
ClusterPerformance = Literal["needs_review", "solid", "consolidate"]
ClusterStudyPattern = Literal["unrecorded", "lower", "higher", "comparable", "intermediate"]


class AIModelStatus(BaseModel):
    """Disponibilité et provenance du dernier modèle sauvegardé."""

    model_name: str
    trained: bool
    available: bool
    training_sample_count: int
    last_trained_at: datetime | None
    metrics: dict[str, float] = Field(default_factory=dict)
    methodology: str | None = None
    message: str


class AIStatusResponse(BaseModel):
    """État des trois modèles ML."""

    data_source: str
    decision_tree: AIModelStatus
    linear_regression: AIModelStatus
    kmeans: AIModelStatus


class AIModelTrainingResult(BaseModel):
    """Résultat d'une tentative d'entraînement pour un modèle."""

    model_name: str
    trained_this_run: bool
    available: bool
    training_sample_count: int
    last_trained_at: datetime | None
    metrics: dict[str, float] = Field(default_factory=dict)
    methodology: str | None = None
    message: str


class AITrainingResponse(BaseModel):
    """Résultats indépendants de l'entraînement des trois modèles."""

    data_source: str
    decision_tree: AIModelTrainingResult
    linear_regression: AIModelTrainingResult
    kmeans: AIModelTrainingResult


class FeatureImportance(BaseModel):
    """Importance globale d'une caractéristique du Decision Tree."""

    feature: str
    importance: float


class ModuleClassification(BaseModel):
    """Classification pédagogique d'un module."""

    module_id: int
    module_name: str
    predicted_priority: PedagogicalPriority
    explanation: str
    rules_context: list[str]


class DecisionTreeResponse(BaseModel):
    """Classifications, importances et limites du classificateur."""

    available: bool
    model_name: str
    training_sample_count: int
    label_source: str | None
    metrics: dict[str, float] = Field(default_factory=dict)
    feature_importances: list[FeatureImportance]
    classifications: list[ModuleClassification]
    limitations: list[str]
    explanation: str
    data_source: str


class LinearRegressionPrediction(BaseModel):
    """Estimation de prochaine note pour un module."""

    module_id: int
    model_name: str
    prediction_available: bool
    predicted_score: float | None
    explanation: str
    training_sample_count: int
    evaluation_metrics: dict[str, float] = Field(default_factory=dict)
    last_trained_at: datetime | None
    data_source: str


class ClusterProfile(BaseModel):
    """Interprétation d'un centroïde K-Means dans les unités originales."""

    cluster_id: int
    interpretation: str
    average_score: float
    trend: float
    total_study_minutes: float
    assessment_count: float
    score_std: float
    performance: ClusterPerformance | None = None
    study_pattern: ClusterStudyPattern | None = None


class ModuleCluster(BaseModel):
    """Cluster attribué à un module."""

    module_id: int
    module_name: str
    cluster_id: int
    interpretation: str


class KMeansResponse(BaseModel):
    """Regroupements non supervisés et interprétation des centroïdes."""

    available: bool
    model_name: str
    training_sample_count: int
    cluster_count: int | None
    metrics: dict[str, float] = Field(default_factory=dict)
    modules: list[ModuleCluster]
    profiles: list[ClusterProfile]
    reason: ClusterReason | None = None
    has_study_sessions: bool = False
    explanation: str
    data_source: str


class ModuleObservation(BaseModel):
    """Historique et indicateurs effectivement observés pour le compte actif."""

    module_id: int
    module_name: str
    average_score: float | None
    trend: float | None
    total_study_minutes: int
    study_session_count: int
    recent_scores: list[float]


class AIInsightsResponse(BaseModel):
    """Synthèse des sorties ML disponibles et de leurs limites."""

    data_source: str
    models: AIStatusResponse
    decision_tree: DecisionTreeResponse
    linear_regression: AIModelStatus
    regression_predictions: list[LinearRegressionPrediction]
    clusters: KMeansResponse
    module_observations: list[ModuleObservation] = Field(default_factory=list)
    limitations: list[str]
