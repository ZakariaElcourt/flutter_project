"""Chargement et calcul de la régression OULAD partagée."""

import json
from dataclasses import dataclass
from math import isfinite
from pathlib import Path

from app.ml.preprocessing.data_preprocessor import REGRESSION_FEATURE_COLUMNS


def _number(value: object) -> float:
    if type(value) not in (int, float) or not isfinite(value):
        raise ValueError("Les coefficients et métriques doivent être finis.")
    return float(value)


@dataclass(frozen=True)
class SharedRegression:
    intercept: float
    coefficients: tuple[float, ...]
    training_sample_count: int
    metrics: dict[str, float]

    def predict(self, features: tuple[float, ...]) -> float:
        return self.intercept + sum(
            weight * value
            for weight, value in zip(self.coefficients, features, strict=True)
        )


def load_shared_regression(path: Path) -> SharedRegression:
    payload = json.loads(path.read_text(encoding="utf-8"))
    if (
        not isinstance(payload, dict)
        or payload.get("model_type") != "linear_regression"
        or payload.get("training_dataset") != "OULAD"
        or payload.get("feature_names") != list(REGRESSION_FEATURE_COLUMNS)
        or payload.get("score_range") != [0, 20]
    ):
        raise ValueError("Le format du modèle OULAD est incompatible.")
    weights = payload.get("coefficients")
    evaluation = payload.get("evaluation")
    count = payload.get("training_sample_count")
    if (
        not isinstance(weights, dict)
        or set(weights) != set(REGRESSION_FEATURE_COLUMNS)
        or not isinstance(evaluation, dict)
        or evaluation.get("split") != "held_out_students"
        or type(count) is not int
        or count <= 0
    ):
        raise ValueError("Les métadonnées OULAD sont incomplètes.")
    mae = _number(evaluation.get("mae_model"))
    baseline_mae = _number(evaluation.get("mae_baseline"))
    if not (0 <= mae <= 20 and 0 <= baseline_mae <= 20):
        raise ValueError("Les métriques OULAD sont hors intervalle.")
    return SharedRegression(
        intercept=_number(payload.get("intercept")),
        coefficients=tuple(_number(weights[name]) for name in REGRESSION_FEATURE_COLUMNS),
        training_sample_count=count,
        metrics={
            "oulad_held_out_students_mae": mae,
            "oulad_held_out_students_last_grade_mae": baseline_mae,
        },
    )
