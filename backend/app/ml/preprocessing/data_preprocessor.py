"""Préparation des caractéristiques depuis les données SQLite réelles."""

from collections import defaultdict
from dataclasses import dataclass
from datetime import date
from statistics import mean
from typing import Sequence

import numpy as np
import pandas as pd
from sqlalchemy import select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.models import Assessment
from app.services.calculation_service import (
    CalculationDatabaseError,
    get_module_statistics,
)

MODULE_FEATURE_COLUMNS = (
    "average_score",
    "trend",
    "total_study_minutes",
    "assessment_count",
    "score_std",
    "coefficient",
)
MODEL_FEATURE_COLUMNS = (
    "average_score",
    "trend",
    "total_study_minutes",
    "assessment_count",
    "score_std",
)
REGRESSION_FEATURE_COLUMNS = (
    "assessment_number",
    "previous_score",
    "previous_average",
)


@dataclass(frozen=True)
class RegressionDataset:
    """Échantillons chronologiques, avec dates conservées hors des features."""

    features: pd.DataFrame
    targets: np.ndarray
    target_dates: tuple[date, ...]


def _load_assessments(db: Session, user_id: int) -> list[Assessment]:
    statement = select(Assessment).where(
        Assessment.user_id == user_id,
    ).order_by(
        Assessment.module_id,
        Assessment.assessment_date,
        Assessment.id,
    )
    try:
        return list(db.scalars(statement).all())
    except SQLAlchemyError as exc:
        db.rollback()
        raise CalculationDatabaseError(
            "Impossible de charger les évaluations pour le traitement ML."
        ) from exc


def build_module_feature_frame(db: Session, user_id: int) -> pd.DataFrame:
    """Construit une ligne par module; les identifiants restent des métadonnées."""
    statistics = get_module_statistics(db, user_id=user_id)
    assessments = _load_assessments(db, user_id)
    scores_by_module: dict[int, list[float]] = defaultdict(list)
    for assessment in assessments:
        scores_by_module[assessment.module_id].append(assessment.score)

    records: list[dict[str, int | float | str | None]] = []
    for item in statistics:
        scores = scores_by_module[item.id]
        records.append(
            {
                "module_id": item.id,
                "module_name": item.name,
                "average_score": item.average,
                "trend": item.evolution,
                "total_study_minutes": item.total_study_duration,
                "study_session_count": item.study_session_count,
                "recent_scores": tuple(scores[-8:]),
                "assessment_count": item.assessment_count,
                "score_std": float(np.std(scores)) if scores else None,
                "coefficient": item.coefficient,
            }
        )
    return pd.DataFrame(
        records,
        columns=(
            "module_id",
            "module_name",
            *MODULE_FEATURE_COLUMNS,
            "study_session_count",
            "recent_scores",
        ),
    )


def get_model_feature_matrix(
    module_frame: pd.DataFrame,
    *,
    minimum_assessments: int = 1,
) -> tuple[pd.DataFrame, pd.DataFrame]:
    """Exclut les modules sans résultats et impute les indicateurs indisponibles."""
    if minimum_assessments < 1:
        raise ValueError("minimum_assessments doit être supérieur ou égal à 1.")

    eligible = module_frame.loc[
        module_frame["average_score"].notna()
        & (module_frame["assessment_count"] >= minimum_assessments)
    ].copy()
    features = eligible.loc[:, MODEL_FEATURE_COLUMNS].copy()
    features = features.fillna(0.0).astype(float)
    return eligible, features


def build_regression_dataset(db: Session, user_id: int) -> RegressionDataset:
    """Génère des cibles réelles; chaque ligne n'utilise que les notes antérieures."""
    assessments = _load_assessments(db, user_id)
    histories: dict[int, list[Assessment]] = defaultdict(list)
    for assessment in assessments:
        histories[assessment.module_id].append(assessment)

    samples: list[tuple[date, int, int, dict[str, float], float]] = []
    for module_id, history in histories.items():
        scores = [assessment.score for assessment in history]
        for target_index in range(1, len(history)):
            target = history[target_index]
            samples.append(
                (
                    target.assessment_date,
                    module_id,
                    target.id,
                    {
                        "assessment_number": float(target_index + 1),
                        "previous_score": float(scores[target_index - 1]),
                        "previous_average": float(mean(scores[:target_index])),
                    },
                    float(target.score),
                )
            )

    samples.sort(key=lambda sample: (sample[0], sample[1], sample[2]))
    features = pd.DataFrame(
        [sample[3] for sample in samples],
        columns=REGRESSION_FEATURE_COLUMNS,
        dtype=float,
    )
    targets = np.asarray([sample[4] for sample in samples], dtype=float)
    target_dates = tuple(sample[0] for sample in samples)
    return RegressionDataset(features, targets, target_dates)


def build_next_prediction_features(scores: Sequence[float]) -> pd.DataFrame:
    """Prépare la prochaine note uniquement à partir de l'historique fourni."""
    if not scores:
        raise ValueError("Au moins une note antérieure est nécessaire.")
    return pd.DataFrame(
        [
            {
                "assessment_number": float(len(scores) + 1),
                "previous_score": float(scores[-1]),
                "previous_average": float(mean(scores)),
            }
        ],
        columns=REGRESSION_FEATURE_COLUMNS,
    )
