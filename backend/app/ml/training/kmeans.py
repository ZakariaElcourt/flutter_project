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
    if sample_count < 3:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                "Il faut au moins 3 modules avec deux évaluations "
                "pour entraîner ce clustering."
            ),
        )

    scaler = StandardScaler()
    scaled_features = scaler.fit_transform(
        features.loc[:, MODEL_FEATURE_COLUMNS]
    )
    distinct_count = len(np.unique(scaled_features, axis=0))
    if distinct_count < 2:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                "Les modules disponibles ne présentent pas assez de profils "
                "distincts pour former au moins deux groupes."
            ),
        )

    # Limit singleton-heavy partitions when the account has few modules.
    cluster_count = min(n_clusters, distinct_count, max(2, sample_count // 2))
    model = KMeans(
        n_clusters=cluster_count,
        n_init=10,
        random_state=42,
    )
    labels = model.fit_predict(scaled_features)
    label_count = len(np.unique(labels))
    if label_count != cluster_count:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=sample_count,
            message=(
                "K-Means n'a pas pu former tous les clusters demandés avec "
                "des groupes non vides; entraînement différé."
            ),
        )
    metrics = {"inertia": float(model.inertia_)}
    if 2 <= label_count < sample_count:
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
