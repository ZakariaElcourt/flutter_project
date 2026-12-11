"""Entraînement des modèles ML."""

from dataclasses import dataclass, field
from typing import Any


@dataclass(frozen=True)
class TrainingOutcome:
    """Résultat d'une tentative d'entraînement, réussie ou insuffisante."""

    artifact: Any | None
    training_sample_count: int
    metrics: dict[str, float] = field(default_factory=dict)
    message: str = ""
    methodology: str | None = None
