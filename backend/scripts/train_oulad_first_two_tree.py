"""Train the experimental OULAD stump from the first two submitted grades."""
import argparse
import json
from pathlib import Path

import pandas as pd
from sklearn.metrics import balanced_accuracy_score, confusion_matrix, precision_score, recall_score
from sklearn.tree import DecisionTreeClassifier

def train(dataset: Path) -> dict:
    keys = ["id_student", "code_module", "code_presentation"]
    notes = pd.read_csv(dataset / "studentAssessment.csv")
    assignments = pd.read_csv(dataset / "assessments.csv")
    students = pd.read_csv(dataset / "studentInfo.csv")
    for key in ("score", "date_submitted", "is_banked"):
        notes[key] = pd.to_numeric(notes[key], errors="coerce")
    notes = notes.loc[notes["score"].between(0, 100) & notes["is_banked"].eq(0)].dropna(subset=["date_submitted"])
    notes = notes.merge(assignments[["id_assessment", "code_module", "code_presentation"]], on="id_assessment", validate="many_to_one")
    notes = notes.sort_values(keys + ["date_submitted", "id_assessment"], kind="stable")
    first_two = notes.groupby(keys, sort=False).head(2)
    features = first_two.groupby(keys, as_index=False).agg(average_score=("score", "mean"), count=("score", "size"))
    features = features.loc[features["count"] == 2].copy()
    features["average_score"] /= 5
    targets = students.loc[students["final_result"].isin(["Fail", "Pass", "Distinction"]), keys + ["final_result"]].copy()
    targets["target_fail"] = targets["final_result"].eq("Fail").astype(int)
    data = features.merge(targets[keys + ["target_fail"]], on=keys, validate="one_to_one")
    cohort = "2014J"
    test = data.loc[data["code_presentation"].eq(cohort)]
    training = data.loc[data["code_presentation"].lt(cohort) & ~data["id_student"].isin(test["id_student"])]
    if training.empty or test.empty or training["target_fail"].nunique()!=2 or test["target_fail"].nunique()!=2:
        raise ValueError("Expected both classes in the older cohorts and 2014J.")
    if set(training["id_student"]) & set(test["id_student"]):
        raise ValueError("Student overlap between train and test.")
    model = DecisionTreeClassifier(max_depth=1, min_samples_leaf=100, class_weight="balanced", random_state=42)
    model.fit(training[["average_score"]], training["target_fail"])
    truth = test["target_fail"]
    if model.tree_.node_count != 3:
        raise ValueError("The model did not learn a single decision split.")
    def metrics(prediction):
        tn, fp, fn, tp = confusion_matrix(truth, prediction, labels=[0, 1]).ravel()
        return {
            "balanced_accuracy": float(balanced_accuracy_score(truth, prediction)),
            "precision_fail": float(precision_score(truth, prediction, zero_division=0)),
            "recall_fail": float(recall_score(truth, prediction, zero_division=0)),
            "false_positives": int(fp),
            "true_positives": int(tp),
        }
    left=int(model.classes_[model.tree_.value[model.tree_.children_left[0]][0].argmax()])
    right=int(model.classes_[model.tree_.value[model.tree_.children_right[0]][0].argmax()])
    return {
        "model_type": "decision_stump",
        "training_dataset": "OULAD",
        "feature": "average_first_two_grades",
        "threshold": float(model.tree_.threshold[0]),
        "left_class": left,
        "right_class": right,
        "classes": {"0": "no_signal", "1": "review_signal"},
        "training_sample_count": len(training),
        "evaluation": {
            "split": "held_out_presentation_and_students",
            "test_presentation": cohort,
            "test_examples": len(test),
            "test_students": int(test["id_student"].nunique()),
            "model": metrics(model.predict(test[["average_score"]])),
            "baseline_average_under_10": metrics(test["average_score"].lt(10).astype(int)),
        },
    }

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset", type=Path, required=True)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    result = json.dumps(train(args.dataset), indent=2) + "\n"
    if args.output:
        args.output.write_text(result, encoding="utf-8")
    print(result, end="")
