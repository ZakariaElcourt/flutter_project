"""Arbre de décision partagé OULAD, sans lecture d'objets sérialisés exécutables."""

import json
from dataclasses import dataclass
from math import isfinite
from pathlib import Path


@dataclass(frozen=True)
class SharedTree:
    threshold: float
    left_class: int
    right_class: int
    training_sample_count: int
    metrics: dict[str, float]

    def suggests_review(self, average: float) -> bool:
        return (self.left_class if average <= self.threshold else self.right_class) == 1


def load_shared_tree(path: Path) -> SharedTree:
    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict) or (
        payload.get("model_type") != "decision_stump"
        or payload.get("training_dataset") != "OULAD"
        or payload.get("feature") != "average_first_two_grades"
        or payload.get("classes") != {"0": "no_signal", "1": "review_signal"}
    ):
        raise ValueError("Format d'arbre OULAD incompatible.")
    threshold = payload.get("threshold")
    classes = (payload.get("left_class"), payload.get("right_class"))
    count = payload.get("training_sample_count")
    evaluation = payload.get("evaluation")
    if (
        type(threshold) not in (int, float)
        or not 0 <= threshold <= 20
        or any(type(value) is not int for value in classes)
        or set(classes) != {0, 1}
        or type(count) is not int
        or count <= 0
        or not isinstance(evaluation, dict)
        or evaluation.get("split") != "held_out_presentation_and_students"
    ):
        raise ValueError("Données d'arbre OULAD incompatibles.")
    metrics: dict[str, float] = {}
    for group, suffix in (("model", ""), ("baseline_average_under_10", "_baseline")):
        raw = evaluation.get(group)
        if not isinstance(raw, dict):
            raise ValueError("Métriques d'arbre OULAD manquantes.")
        for key in ("balanced_accuracy", "precision_fail", "recall_fail"):
            value = raw.get(key)
            if type(value) not in (int, float) or not isfinite(value) or not 0 <= value <= 1:
                raise ValueError("Métriques d'arbre OULAD invalides.")
            metrics[f"oulad_{key}{suffix}"] = float(value)
    return SharedTree(float(threshold), classes[0], classes[1], count, metrics)
