"""Régression linéaire et validation chronologique des notes."""

import math

import numpy as np
from sklearn.linear_model import LinearRegression
from sklearn.metrics import mean_absolute_error, mean_squared_error

from app.ml.preprocessing.data_preprocessor import (
    REGRESSION_FEATURE_COLUMNS,
    RegressionDataset,
)
from app.ml.training import TrainingOutcome


MINIMUM_TRAINING_SAMPLES = 4


def train_linear_regression(dataset: RegressionDataset) -> TrainingOutcome:
    """Évalue sur les échantillons futurs, puis ajuste le modèle sur l'historique."""
    sample_count = len(dataset.targets)
    if sample_count < MINIMUM_TRAINING_SAMPLES:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                f"Au moins {MINIMUM_TRAINING_SAMPLES} transitions réelles entre "
                "évaluations sont nécessaires; chaque cible est construite "
                "uniquement avec les notes antérieures."
            ),
        )

    unique_dates = sorted(set(dataset.target_dates))
    if len(unique_dates) < 2:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                "La validation chronologique nécessite des dates de cibles "
                "distinctes et ordonnées."
            ),
        )

    validation_date_count = max(1, math.ceil(len(unique_dates) * 0.2))
    validation_start = unique_dates[-validation_date_count]
    training_indices = [
        index
        for index, target_date in enumerate(dataset.target_dates)
        if target_date < validation_start
    ]
    validation_indices = [
        index
        for index, target_date in enumerate(dataset.target_dates)
        if target_date >= validation_start
    ]
    if len(training_indices) < 2 or not validation_indices:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                "L'historique ne permet pas de constituer un entraînement et "
                "une validation chronologique."
            ),
        )

    features = dataset.features.loc[:, REGRESSION_FEATURE_COLUMNS]
    temporal_model = LinearRegression()
    temporal_model.fit(
        features.iloc[training_indices],
        dataset.targets[training_indices],
    )
    validation_predictions = temporal_model.predict(
        features.iloc[validation_indices]
    )
    validation_targets = dataset.targets[validation_indices]
    metrics = {
        "chronological_validation_mae": float(
            mean_absolute_error(validation_targets, validation_predictions)
        ),
        "chronological_validation_rmse": float(
            np.sqrt(mean_squared_error(validation_targets, validation_predictions))
        ),
        "chronological_validation_samples": float(len(validation_indices)),
    }

    final_model = LinearRegression()
    final_model.fit(features, dataset.targets)
    return TrainingOutcome(
        artifact={
            "estimator": final_model,
            "feature_columns": list(REGRESSION_FEATURE_COLUMNS),
        },
        training_sample_count=sample_count,
        metrics=metrics,
        message=(
            "Validation réalisée sur les dernières observations chronologiques. "
            "Le modèle de production est ensuite ajusté sur toutes les "
            "transitions réelles disponibles."
        ),
        methodology=(
            "Les caractéristiques d'une évaluation ne contiennent que les notes "
            "antérieures; l'ordre temporel est conservé lors de la validation."
        ),
    )
