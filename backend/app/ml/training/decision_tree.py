"""Decision Tree avec étiquettes provisoires issues de règles documentées."""

import pandas as pd
from sklearn.metrics import accuracy_score
from sklearn.tree import DecisionTreeClassifier

from app.ml.preprocessing.data_preprocessor import (
    MODEL_FEATURE_COLUMNS,
    get_model_feature_matrix,
)
from app.ml.training import TrainingOutcome


LABEL_SOURCE = "provisional_pedagogical_rules"
LABEL_LIMITATION = (
    "Les classes HIGH/MEDIUM/LOW sont dérivées des mêmes seuils pédagogiques; "
    "elles ne constituent pas des annotations indépendantes et ne démontrent "
    "pas une capacité de généralisation."
)


def _rule_label(average: float, trend: float) -> str:
    if average < 10 or trend <= -3:
        return "HIGH"
    if average < 12 or trend < 0:
        return "MEDIUM"
    return "LOW"


def train_decision_tree(module_frame: pd.DataFrame) -> TrainingOutcome:
    eligible, features = get_model_feature_matrix(module_frame)
    count = len(eligible)
    if count < 3:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=count,
            message=(
                "Au moins trois modules avec une évaluation sont nécessaires "
                "pour entraîner le classificateur."
            ),
            methodology=LABEL_LIMITATION,
        )

    labels = [
        _rule_label(
            float(row.average_score),
            float(row.trend) if pd.notna(row.trend) else 0.0,
        )
        for row in eligible.itertuples()
    ]
    if len(set(labels)) < 2:
        return TrainingOutcome(
            artifact=None,
            training_sample_count=count,
            message=(
                "Les données disponibles ne produisent qu'une seule classe "
                "selon les règles pédagogiques; entraînement différé."
            ),
            methodology=LABEL_LIMITATION,
        )

    model = DecisionTreeClassifier(
        max_depth=4,
        min_samples_leaf=1,
        class_weight="balanced",
        random_state=42,
    )
    model.fit(features.loc[:, MODEL_FEATURE_COLUMNS], labels)
    rule_label_agreement = accuracy_score(
        labels,
        model.predict(features.loc[:, MODEL_FEATURE_COLUMNS]),
    )
    return TrainingOutcome(
        artifact=model,
        training_sample_count=count,
        metrics={"training_rule_label_agreement": float(rule_label_agreement)},
        message=(
            "Modèle entraîné sur les modules disponibles. L'accord avec les "
            "étiquettes de règles est un indicateur sur l'entraînement, pas une "
            "mesure de généralisation."
        ),
        methodology=LABEL_LIMITATION,
    )
