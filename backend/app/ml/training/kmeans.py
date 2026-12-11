"""Clustering K-Means des modules avec caractéristiques standardisées."""

import numpy as np
import pandas as pd
from sklearn.cluster import KMeans
from sklearn.metrics import silhouette_score
from sklearn.preprocessing import StandardScaler

from app.ml.preprocessing.data_preprocessor import (
    MODEL_FEATURE_COLUMNS,
    get_model_feature_matrix,
)
from app.ml.training import TrainingOutcome


def train_kmeans(
    module_frame: pd.DataFrame,
    *,
    n_clusters: int = 3,
) -> TrainingOutcome:
    """Entraîne K-Means uniquement si assez de modules distincts sont disponibles."""
    if n_clusters < 2:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=0,
            message="K-Means nécessite au moins deux clusters.",
        )

    eligible, features = get_model_feature_matrix(
        module_frame,
        minimum_assessments=2,
    )
    sample_count = len(eligible)
    if sample_count < n_clusters:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                f"Il faut au moins {n_clusters} modules avec deux évaluations "
                "pour entraîner ce clustering."
            ),
        )

    scaler = StandardScaler()
    scaled_features = scaler.fit_transform(
        features.loc[:, MODEL_FEATURE_COLUMNS]
    )
    if np.unique(scaled_features, axis=0).shape[0] < n_clusters:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                "Les modules disponibles ne présentent pas assez de profils "
                "distincts pour former le nombre de clusters demandé."
            ),
        )

    model = KMeans(
        n_clusters=n_clusters,
        n_init=10,
        random_state=42,
    )
    labels = model.fit_predict(scaled_features)
    if len(set(labels)) < n_clusters:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                "K-Means n'a pas pu former tous les clusters demandés avec "
                "des groupes non vides; entraînement différé."
            ),
        )
    metrics = {"inertia": float(model.inertia_)}
    if len(set(labels)) > 1 and sample_count > len(set(labels)):
        metrics["silhouette_score"] = float(
            silhouette_score(scaled_features, labels)
        )

    return TrainingOutcome(
        artifact={
            "estimator": model,
            "scaler": scaler,
            "feature_columns": list(MODEL_FEATURE_COLUMNS),
        },
        training_sample_count=sample_count,
        metrics=metrics,
        message=(
            "Clustering entraîné après standardisation; les profils sont "
            "interprétés à partir des centroïdes et non de leurs numéros."
        ),
        methodology=(
            "Apprentissage non supervisé exploratoire; les groupes ne sont ni "
            "des notes ni des diagnostics pédagogiques."
        ),
    )
