"""Orchestration des entraînements, chargements et prédictions ML."""

import logging
import os
import pickle
from datetime import datetime, timezone
from pathlib import Path
from tempfile import NamedTemporaryFile
from typing import Any

import joblib
import numpy as np
import pandas as pd
from sklearn.linear_model import LinearRegression
from sklearn.tree import DecisionTreeClassifier
from sklearn.utils.validation import check_is_fitted
from sqlalchemy import func, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.ml.prediction.shared_regression import SharedRegression, load_shared_regression
from app.ml.prediction.shared_tree import SharedTree, load_shared_tree
from app.ml.preprocessing.data_preprocessor import (
    MODEL_FEATURE_COLUMNS,
    REGRESSION_FEATURE_COLUMNS,
    build_module_feature_frame,
    build_next_prediction_features,
    build_regression_dataset,
    get_model_feature_matrix,
)
from app.ml.training import TrainingOutcome
from app.ml.training.decision_tree import (
    LABEL_SOURCE,
    train_decision_tree,
)
from app.ml.training.kmeans import train_kmeans
from app.ml.training.linear_regression import train_linear_regression
from app.models import Assessment, Module
from app.schemas.ai import (
    AIInsightsResponse,
    AIModelStatus,
    AIModelTrainingResult,
    AIStatusResponse,
    AITrainingResponse,
    ClusterPerformance,
    ClusterProfile,
    ClusterReason,
    ClusterStudyPattern,
    DecisionTreeResponse,
    FeatureImportance,
    KMeansResponse,
    LinearRegressionPrediction,
    ModuleClassification,
    ModuleCluster,
    ModuleObservation,
    PedagogicalPriority,
)
from app.services.calculation_service import CalculationDatabaseError

logger = logging.getLogger(__name__)

DATA_SOURCE = (
    "Données réelles des modules, évaluations et séances de révision "
    "de la base SQLite configurée."
)
MODEL_DIR = Path(__file__).resolve().parents[1] / "saved_models"
SHARED_REGRESSION_PATH = MODEL_DIR.parent / "pretrained" / "oulad_next_grade.json"
SHARED_REGRESSION_NAME = "Linear Regression (OULAD)"
SHARED_REGRESSION_SOURCE = (
    "Modèle préentraîné sur OULAD; prédiction à partir des notes du compte "
    "connecté dans SQLite."
)
SHARED_REGRESSION_METHODOLOGY = (
    "Évaluation sur des étudiants OULAD absents de l'entraînement. "
    "La précision n'a pas été validée à l'ENIAD."
)
SHARED_TREE_PATH = MODEL_DIR.parent / "pretrained" / "oulad_first_two_tree.json"
SHARED_TREE_NAME = "Decision Tree (OULAD)"
SHARED_TREE_LABEL_SOURCE = "oulad_first_two_grades"
SHARED_TREE_SOURCE = "OULAD, deux premières notes du module dans SQLite."
SHARED_TREE_METHOD = (
    "Arbre expérimental évalué sur la cohorte OULAD 2014J, sans étudiant "
    "commun avec l'entraînement. Non validé à l'ENIAD."
)
_SHR_TREE_LIMITS = [
    "Un signal suggère une révision; il ne prédit pas la réussite individuelle.",
    "Plus de la moitié des alertes du test OULAD étaient de fausses alertes.",
    "Dans OULAD, l'ordre de remise sert d'approximation de l'ordre des notes disponibles.",
]
MODEL_NAMES = {
    "decision_tree": "Decision Tree Classifier",
    "linear_regression": "Linear Regression",
    "kmeans": "K-Means Clustering",
}
MODEL_FILENAMES = {
    "decision_tree": "decision_tree.joblib",
    "linear_regression": "linear_regression.joblib",
    "kmeans": "kmeans.joblib",
}
_LIMITATIONS = [
    (
        "Les labels HIGH/MEDIUM/LOW du Decision Tree sont provisoires et "
        "dérivés de règles, pas d'annotations indépendantes."
    ),
    (
        "La régression estime une note à partir d'historiques chronologiques; "
        "une estimation n'est ni une certitude ni une garantie de résultat."
    ),
    (
        "K-Means décrit des groupes exploratoires; les clusters ne sont ni "
        "des diagnostics ni des catégories pédagogiques validées."
    ),
]


class AIModuleNotFoundError(Exception):
    """Le module demandé pour une prédiction n'existe pas."""


class MLModelLoadError(Exception):
    """Un modèle sauvegardé ne peut pas être chargé ou validé."""


class MLModelPersistenceError(Exception):
    """Un modèle entraîné ne peut pas être sauvegardé."""


def _model_path(model_key: str, user_id: int) -> Path:
    return MODEL_DIR / str(user_id) / MODEL_FILENAMES[model_key]


def _load_model(model_key: str, user_id: int) -> dict[str, Any] | None:
    model_path = _model_path(model_key, user_id)
    try:
        payload = joblib.load(model_path)
    except FileNotFoundError:
        return None
    except (
        OSError,
        EOFError,
        ValueError,
        TypeError,
        AttributeError,
        ImportError,
        IndexError,
        KeyError,
        OverflowError,
        pickle.UnpicklingError,
    ) as exc:
        raise MLModelLoadError(
            f"Le modèle sauvegardé « {MODEL_NAMES[model_key]} » est illisible."
        ) from exc

    if (
        not isinstance(payload, dict)
        or not isinstance(payload.get("metadata"), dict)
        or "artifact" not in payload
    ):
        raise MLModelLoadError(
            f"Le fichier du modèle « {MODEL_NAMES[model_key]} » est invalide."
        )
    if model_key in ("decision_tree", "linear_regression"):
        try:
            _validate_personal_predictor(model_key, payload)
        except (ValueError, TypeError, AttributeError, OverflowError) as exc:
            raise MLModelLoadError(
                f"Le modèle sauvegardé « {MODEL_NAMES[model_key]} » est incompatible."
            ) from exc
    return payload


def _validate_personal_predictor(model_key: str, payload: dict[str, Any]) -> None:
    """Vérifie le contrat des artefacts personnels avant de les annoncer."""
    metadata = payload["metadata"]
    sample_count = metadata.get("training_sample_count", 0)
    metrics = metadata.get("metrics", {})
    if (
        type(sample_count) is not int
        or sample_count < 0
        or not isinstance(metrics, dict)
        or any(
            not isinstance(name, str)
            or type(value) not in (int, float)
            or not np.isfinite(float(value))
            for name, value in metrics.items()
        )
        or (
            metadata.get("methodology") is not None
            and not isinstance(metadata["methodology"], str)
        )
    ):
        raise ValueError("Métadonnées de prédiction invalides.")
    _read_metadata_datetime(metadata)

    artifact = payload["artifact"]
    if model_key == "decision_tree":
        if not isinstance(artifact, DecisionTreeClassifier):
            raise ValueError("Classificateur attendu.")
        estimator = artifact
        columns = MODEL_FEATURE_COLUMNS
        check_is_fitted(estimator, attributes=["tree_", "classes_"])
        if (
            estimator.n_outputs_ != 1
            or not set(estimator.classes_).issubset({"HIGH", "MEDIUM", "LOW"})
            or not np.isfinite(estimator.feature_importances_).all()
        ):
            raise ValueError("Classes ou importance non valides.")
    else:
        if not isinstance(artifact, dict) or not isinstance(
            artifact.get("estimator"), LinearRegression
        ):
            raise ValueError("Régression linéaire attendue.")
        estimator = artifact["estimator"]
        columns = REGRESSION_FEATURE_COLUMNS
        if tuple(artifact.get("feature_columns", ())) != columns:
            raise ValueError("Variables de régression incompatibles.")
        check_is_fitted(estimator, attributes=["coef_", "intercept_"])
        if (
            np.shape(estimator.coef_) != (len(columns),)
            or np.ndim(estimator.intercept_) != 0
            or not np.isfinite(estimator.coef_).all()
            or not np.isfinite(estimator.intercept_)
        ):
            raise ValueError("Coefficients de régression non valides.")
    if estimator.n_features_in_ != len(columns) or tuple(
        getattr(estimator, "feature_names_in_", columns)
    ) != columns:
        raise ValueError("Variables du modèle incompatibles.")


def _load_personal_predictor(model_key: str, user_id: int) -> dict[str, Any] | None:
    """L'archive n'est pas modifiée; le repli partagé est géré par l'appelant."""
    try:
        return _load_model(model_key, user_id)
    except MLModelLoadError:
        logger.warning("Modèle personnel %s inutilisable; tentative de repli OULAD.", model_key)
        return None


def _save_model(
    model_key: str,
    user_id: int,
    artifact: Any,
    metadata: dict[str, Any],
) -> None:
    temporary_path: Path | None = None
    try:
        destination = _model_path(model_key, user_id)
        destination.parent.mkdir(parents=True, exist_ok=True)
        with NamedTemporaryFile(
            prefix=f"{model_key}_",
            suffix=".tmp",
            dir=MODEL_DIR,
            delete=False,
        ) as temporary_file:
            temporary_path = Path(temporary_file.name)
        joblib.dump(
            {"artifact": artifact, "metadata": metadata},
            temporary_path,
        )
        os.replace(temporary_path, destination)
    except (OSError, ValueError, TypeError, pickle.PicklingError) as exc:
        raise MLModelPersistenceError(
            f"Impossible de sauvegarder le modèle « {MODEL_NAMES[model_key]} »."
        ) from exc
    finally:
        if temporary_path is not None and temporary_path.exists():
            try:
                temporary_path.unlink()
            except OSError:
                logger.warning(
                    "Impossible de supprimer le fichier temporaire %s.",
                    temporary_path,
                    exc_info=True,
                )


def _read_metadata_datetime(metadata: dict[str, Any]) -> datetime | None:
    trained_at = metadata.get("trained_at")
    if not isinstance(trained_at, str):
        return None
    try:
        return datetime.fromisoformat(trained_at)
    except ValueError as exc:
        raise MLModelLoadError(
            "La date d'entraînement enregistrée dans le modèle est invalide."
        ) from exc


def _load_shared_regression() -> SharedRegression | None:
    try:
        return load_shared_regression(SHARED_REGRESSION_PATH)
    except FileNotFoundError:
        return None
    except (OSError, ValueError, OverflowError):
        logger.warning("Modèle partagé OULAD invalide ou illisible.", exc_info=True)
        return None


def _load_shared_tree() -> SharedTree | None:
    try:
        return load_shared_tree(SHARED_TREE_PATH)
    except FileNotFoundError:
        return None
    except (OSError, ValueError, OverflowError):
        logger.warning("Arbre partagé OULAD invalide ou illisible.", exc_info=True)
        return None


def _status_for_model(model_key: str, user_id: int) -> AIModelStatus:
    loader = _load_model if model_key == "kmeans" else _load_personal_predictor
    payload = loader(model_key, user_id)
    if payload is None and model_key == "decision_tree":
        tree = _load_shared_tree()
        if tree is not None:
            return AIModelStatus(
                model_name=SHARED_TREE_NAME,
                trained=True,
                available=True,
                training_sample_count=tree.training_sample_count,
                last_trained_at=None,
                metrics=tree.metrics,
                methodology=SHARED_TREE_METHOD,
                message="Signal de révision expérimental, après deux notes.",
            )
    if payload is None and model_key == "linear_regression":
        shared = _load_shared_regression()
        if shared is not None:
            return AIModelStatus(
                model_name=SHARED_REGRESSION_NAME,
                trained=True,
                available=True,
                training_sample_count=shared.training_sample_count,
                last_trained_at=None,
                metrics=shared.metrics,
                methodology=SHARED_REGRESSION_METHODOLOGY,
                message="Modèle préentraîné partagé disponible.",
            )
    if payload is None:
        return AIModelStatus(
            model_name=MODEL_NAMES[model_key],
            trained=False,
            available=False,
            training_sample_count=0,
            last_trained_at=None,
            message="Aucun modèle sauvegardé; entraînement nécessaire.",
        )

    metadata = payload["metadata"]
    return AIModelStatus(
        model_name=MODEL_NAMES[model_key],
        trained=True,
        available=True,
        training_sample_count=int(metadata.get("training_sample_count", 0)),
        last_trained_at=_read_metadata_datetime(metadata),
        metrics=metadata.get("metrics", {}),
        methodology=metadata.get("methodology"),
        message=str(metadata.get("message", "Modèle sauvegardé disponible.")),
    )


def get_ai_status(
    db: Session,
    user_id: int,
    *,
    clusters: KMeansResponse | None = None,
) -> AIStatusResponse:
    """Distingue modèles prédictifs sauvegardés et analyse descriptive actuelle."""
    regression = _status_for_model("linear_regression", user_id)
    tree = _status_for_model("decision_tree", user_id)
    if clusters is None:
        clusters = get_module_clusters(db, user_id)
    try:
        archived = _status_for_model("kmeans", user_id)
        last_archived_at = archived.last_trained_at
    except MLModelLoadError:
        # Une ancienne archive illisible ne bloque pas les groupes actuels.
        logger.warning("Archive K-Means illisible.", exc_info=True)
        last_archived_at = None
    return AIStatusResponse(
        data_source=(
            f"{DATA_SOURCE} {SHARED_REGRESSION_SOURCE}"
            if regression.model_name == SHARED_REGRESSION_NAME
            else DATA_SOURCE
        ),
        decision_tree=tree,
        linear_regression=regression,
        kmeans=AIModelStatus(
            model_name=clusters.model_name,
            trained=clusters.available,
            available=clusters.available,
            training_sample_count=clusters.training_sample_count,
            last_trained_at=last_archived_at,
            metrics=clusters.metrics,
            methodology=(
                "Les groupes sont ajustés sur les modules actuels du compte. "
                "La date indique le dernier entraînement sauvegardé, s'il existe."
            ),
            message=clusters.explanation,
        ),
    )


def _training_result(
    model_key: str,
    outcome: TrainingOutcome,
    user_id: int,
) -> AIModelTrainingResult:
    if outcome.artifact is not None:
        trained_at = datetime.now(timezone.utc)
        metadata: dict[str, Any] = {
            "trained_at": trained_at.isoformat(),
            "training_sample_count": outcome.training_sample_count,
            "metrics": outcome.metrics,
            "methodology": outcome.methodology,
            "message": outcome.message,
        }
        if model_key == "decision_tree":
            metadata["label_source"] = LABEL_SOURCE
        _save_model(model_key, user_id, outcome.artifact, metadata)
        return AIModelTrainingResult(
            model_name=MODEL_NAMES[model_key],
            trained_this_run=True,
            available=True,
            training_sample_count=outcome.training_sample_count,
            last_trained_at=trained_at,
            metrics=outcome.metrics,
            methodology=outcome.methodology,
            message=outcome.message,
        )

    if model_key == "kmeans":
        return AIModelTrainingResult(
            model_name=MODEL_NAMES[model_key],
            trained_this_run=False,
            available=False,
            training_sample_count=outcome.training_sample_count,
            last_trained_at=None,
            metrics=outcome.metrics,
            methodology=outcome.methodology,
            message=outcome.message,
        )
    current_status = _status_for_model(model_key, user_id)
    previous_status = current_status if current_status.available else None
    message = outcome.message
    if previous_status is not None:
        retained = (
            "Le modèle partagé OULAD reste disponible."
            if previous_status.model_name in (SHARED_REGRESSION_NAME, SHARED_TREE_NAME)
            else "Le modèle précédemment sauvegardé reste disponible."
        )
        message = f"{message} {retained}"
    return AIModelTrainingResult(
        model_name=MODEL_NAMES[model_key],
        trained_this_run=False,
        available=previous_status is not None,
        training_sample_count=outcome.training_sample_count,
        last_trained_at=(
            previous_status.last_trained_at if previous_status is not None else None
        ),
        metrics=outcome.metrics,
        methodology=outcome.methodology,
        message=message,
    )


def train_models(
    db: Session,
    user_id: int,
    *,
    n_clusters: int = 3,
) -> AITrainingResponse:
    """Tente séparément chaque modèle à partir des données SQLite disponibles."""
    module_frame = build_module_feature_frame(db, user_id)
    decision_tree_outcome = train_decision_tree(module_frame)
    regression_outcome = train_linear_regression(
        build_regression_dataset(db, user_id)
    )
    kmeans_outcome = train_kmeans(module_frame, n_clusters=n_clusters)

    return AITrainingResponse(
        data_source=DATA_SOURCE,
        decision_tree=_training_result(
            "decision_tree",
            decision_tree_outcome,
            user_id,
        ),
        linear_regression=_training_result(
            "linear_regression",
            regression_outcome,
            user_id,
        ),
        kmeans=_training_result("kmeans", kmeans_outcome, user_id),
    )


def _classification_context(row: dict[str, Any]) -> list[str]:
    average = float(row["average_score"])
    trend = float(row["trend"]) if pd.notna(row["trend"]) else None
    context: list[str] = []
    if average < 10:
        context.append(f"Moyenne faible: {average:.2f}/20 (< 10/20).")
    elif average < 12:
        context.append(f"Moyenne à renforcer: {average:.2f}/20 (< 12/20).")
    else:
        context.append(f"Moyenne actuelle: {average:.2f}/20.")

    if trend is None:
        context.append("Tendance indisponible: moins de deux évaluations.")
    elif trend < 0:
        context.append(f"Tendance négative: {trend:+.2f} point(s).")
    else:
        context.append(f"Tendance stable ou positive: {trend:+.2f} point(s).")
    return context


def _pedagogical_priority(value: Any) -> PedagogicalPriority:
    if value in ("HIGH", "MEDIUM", "LOW"):
        return value
    raise MLModelLoadError(
        "Le Decision Tree a retourné une classe pédagogique inconnue."
    )


def _get_shared_tree_predictions(
    db: Session, user_id: int, tree: SharedTree
) -> DecisionTreeResponse:
    ranked = (
        select(
            Module.id.label("module_id"),
            Module.name.label("module_name"),
            Assessment.score.label("score"),
            func.row_number().over(
                partition_by=Module.id,
                order_by=(Assessment.assessment_date, Assessment.id),
            ).label("grade_rank"),
        )
        .join(Assessment, Assessment.module_id == Module.id)
        .where(Module.user_id == user_id, Assessment.user_id == user_id)
        .subquery()
    )
    statement = (
        select(
            ranked.c.module_id,
            ranked.c.module_name,
            func.avg(ranked.c.score),
        )
        .where(ranked.c.grade_rank <= 2)
        .group_by(ranked.c.module_id, ranked.c.module_name)
        .having(func.count(ranked.c.score) == 2)
        .order_by(ranked.c.module_id)
    )
    try:
        rows = db.execute(statement).all()
    except SQLAlchemyError as exc:
        db.rollback()
        raise CalculationDatabaseError(
            "Impossible de lire les deux premières notes pour le signal OULAD."
        ) from exc
    classifications = []
    for module_id, module_name, average in rows:
        signal = tree.suggests_review(float(average))
        classifications.append(
            ModuleClassification(
                module_id=module_id,
                module_name=module_name,
                predicted_priority="HIGH" if signal else "LOW",
                explanation=(
                    "Signal expérimental : une révision peut être utile."
                    if signal
                    else "Pas de signal de révision. Cela ne garantit pas la réussite."
                ),
                rules_context=[
                    f"Moyenne des deux premières notes : {average:.2f}/20.",
                ],
            )
        )
    return DecisionTreeResponse(
        available=True,
        model_name=SHARED_TREE_NAME,
        training_sample_count=tree.training_sample_count,
        label_source=SHARED_TREE_LABEL_SOURCE,
        metrics=tree.metrics,
        feature_importances=[],
        classifications=classifications,
        limitations=_SHR_TREE_LIMITS,
        explanation=(
            "Ce signal expérimental utilise uniquement les deux premières notes du module."
            if classifications
            else "Il faut deux notes dans un même module pour afficher le signal expérimental."
        ),
        data_source=SHARED_TREE_SOURCE,
    )


def get_decision_tree_predictions(
    db: Session,
    user_id: int,
) -> DecisionTreeResponse:
    """Classe les modules évalués et fournit contexte, importances et limites."""
    payload = _load_personal_predictor("decision_tree", user_id)
    if payload is None:
        shared_tree = _load_shared_tree()
        if shared_tree is not None:
            return _get_shared_tree_predictions(db, user_id, shared_tree)
        return DecisionTreeResponse(
            available=False,
            model_name=MODEL_NAMES["decision_tree"],
            training_sample_count=0,
            label_source=None,
            feature_importances=[],
            classifications=[],
            limitations=[_LIMITATIONS[0]],
            explanation="Aucun classificateur entraîné n'est disponible.",
            data_source=DATA_SOURCE,
        )

    metadata = payload["metadata"]
    model = payload["artifact"]
    module_frame = build_module_feature_frame(db, user_id)
    eligible, features = get_model_feature_matrix(module_frame)
    if eligible.empty:
        return DecisionTreeResponse(
            available=True,
            model_name=MODEL_NAMES["decision_tree"],
            training_sample_count=int(metadata.get("training_sample_count", 0)),
            label_source=metadata.get("label_source", LABEL_SOURCE),
            metrics=metadata.get("metrics", {}),
            feature_importances=[],
            classifications=[],
            limitations=[_LIMITATIONS[0]],
            explanation=(
                "Le modèle est chargé, mais aucun module évalué n'est "
                "disponible pour la classification."
            ),
            data_source=DATA_SOURCE,
        )

    predictions = model.predict(features.loc[:, MODEL_FEATURE_COLUMNS])
    ordered_importances = sorted(
        zip(MODEL_FEATURE_COLUMNS, model.feature_importances_, strict=True),
        key=lambda item: item[1],
        reverse=True,
    )
    importances = [
        FeatureImportance(feature=name, importance=float(value))
        for name, value in ordered_importances
    ]
    important_features = ", ".join(
        name for name, value in ordered_importances[:3] if value > 0
    )
    if not important_features:
        important_features = "aucune caractéristique discriminante"
    classifications = [
        ModuleClassification(
            module_id=int(row["module_id"]),
            module_name=str(row["module_name"]),
            predicted_priority=_pedagogical_priority(prediction),
            explanation=(
                f"Classe estimée {prediction} par le Decision Tree; "
                "les classes d'entraînement proviennent de règles provisoires. "
                f"Variables importantes dans l'arbre: {important_features}."
            ),
            rules_context=_classification_context(row),
        )
        for row, prediction in zip(
            eligible.to_dict(orient="records"),
            predictions,
            strict=True,
        )
    ]
    return DecisionTreeResponse(
        available=True,
        model_name=MODEL_NAMES["decision_tree"],
        training_sample_count=int(metadata.get("training_sample_count", 0)),
        label_source=metadata.get("label_source", LABEL_SOURCE),
        metrics=metadata.get("metrics", {}),
        feature_importances=importances,
        classifications=classifications,
        limitations=[_LIMITATIONS[0]],
        explanation=(
            "Les prédictions décrivent le modèle ajusté aux données présentes. "
            "Les importances indiquent les variables utilisées par l'arbre; "
            "elles ne prouvent ni causalité ni généralisation."
        ),
        data_source=DATA_SOURCE,
    )


def _load_module_assessments(
    db: Session,
    module_id: int,
    user_id: int,
) -> list[Assessment]:
    statement = (
        select(Assessment)
        .where(
            Assessment.module_id == module_id,
            Assessment.user_id == user_id,
        )
        .order_by(Assessment.assessment_date, Assessment.id)
    )
    try:
        return list(db.scalars(statement).all())
    except SQLAlchemyError as exc:
        db.rollback()
        raise CalculationDatabaseError(
            "Impossible de charger l'historique pour la prédiction ML."
        ) from exc


def predict_module_score(
    db: Session,
    module_id: int,
    user_id: int,
) -> LinearRegressionPrediction:
    """Estime la prochaine note sans extrapoler hors de l'intervalle légal."""
    try:
        module = db.scalar(
            select(Module).where(
                Module.id == module_id,
                Module.user_id == user_id,
            )
        )
    except SQLAlchemyError as exc:
        db.rollback()
        raise CalculationDatabaseError(
            "Impossible de vérifier le module pour la prédiction ML."
        ) from exc
    if module is None:
        raise AIModuleNotFoundError(f"Le module {module_id} est introuvable.")

    history = _load_module_assessments(db, module_id, user_id)
    payload = _load_personal_predictor("linear_regression", user_id)
    metadata = payload["metadata"] if payload is not None else {}
    training_sample_count = int(metadata.get("training_sample_count", 0))
    last_trained_at = (
        _read_metadata_datetime(metadata) if payload is not None else None
    )
    metrics = metadata.get("metrics", {})
    shared = _load_shared_regression() if payload is None else None
    model_name = MODEL_NAMES["linear_regression"]
    data_source = DATA_SOURCE
    if shared is not None:
        model_name = SHARED_REGRESSION_NAME
        data_source = SHARED_REGRESSION_SOURCE
        training_sample_count = shared.training_sample_count
        metrics = shared.metrics

    if len(history) < 2:
        return LinearRegressionPrediction(
            module_id=module_id,
            model_name=model_name,
            prediction_available=False,
            predicted_score=None,
            explanation=(
                "Historique insuffisant: au moins deux évaluations ordonnées "
                "sont nécessaires pour former les caractéristiques de la "
                "prochaine note."
            ),
            training_sample_count=training_sample_count,
            evaluation_metrics=metrics,
            last_trained_at=last_trained_at,
            data_source=data_source,
        )
    if payload is None and shared is None:
        return LinearRegressionPrediction(
            module_id=module_id,
            model_name=model_name,
            prediction_available=False,
            predicted_score=None,
            explanation=(
                "Aucun modèle de régression sauvegardé; entraînez-le avec "
                "des transitions d'évaluations réelles suffisantes."
            ),
            training_sample_count=0,
            last_trained_at=None,
            data_source=data_source,
        )

    scores = [assessment.score for assessment in history]
    features = build_next_prediction_features(scores)
    if shared is not None:
        raw_prediction = shared.predict(tuple(float(value) for value in features.iloc[0]))
        explanation = (
            "Estimation expérimentale à partir du modèle préentraîné OULAD et "
            "des notes antérieures du module. La précision mesurée sur OULAD "
            "ne garantit pas la précision pour les étudiants de l'ENIAD."
        )
    else:
        assert payload is not None
        bundle = payload["artifact"]
        feature_row = features.loc[:, bundle["feature_columns"]]
        raw_prediction = float(bundle["estimator"].predict(feature_row)[0])
        explanation = (
            "Estimation indicative calculée à partir des évaluations antérieures "
            "du module et d'une validation chronologique; elle ne constitue pas "
            "une certitude."
        )
    bounded_prediction = min(20.0, max(0.0, raw_prediction))
    if bounded_prediction != raw_prediction:
        explanation += " La valeur a été bornée à l'intervalle autorisé [0, 20]."

    return LinearRegressionPrediction(
        module_id=module_id,
        model_name=model_name,
        prediction_available=True,
        predicted_score=round(bounded_prediction, 2),
        explanation=explanation,
        training_sample_count=training_sample_count,
        evaluation_metrics=metrics,
        last_trained_at=last_trained_at,
        data_source=data_source,
    )


_PERFORMANCE_LABELS = {
    "needs_review": "Modules à revoir en priorité",
    "solid": "Résultats solides",
    "consolidate": "Acquis à consolider",
}
_STUDY_LABELS = {
    "unrecorded": "aucune séance enregistrée",
    "lower": "temps de révision par note plus faible que dans les autres groupes",
    "higher": "temps de révision par note plus élevé que dans les autres groupes",
    "comparable": "temps de révision renseigné, sans contraste marqué",
    "intermediate": "temps de révision par note intermédiaire",
}


def _cluster_performance(average: float, trend: float) -> ClusterPerformance:
    if average < 10 or trend <= -3:
        return "needs_review"
    if average >= 14 and trend >= 0:
        return "solid"
    return "consolidate"


def _study_patterns(centers: np.ndarray) -> list[ClusterStudyPattern]:
    effort = [
        float(minutes / count) if minutes > 0 and count > 0 else 0.0
        for _, _, minutes, count, _ in centers
    ]
    recorded = [value for value in effort if not np.isclose(value, 0.0)]
    if not recorded:
        return ["unrecorded"] * len(effort)
    minimum, maximum = min(recorded), max(recorded)
    patterns: list[ClusterStudyPattern] = []
    for value in effort:
        if np.isclose(value, 0.0):
            patterns.append("unrecorded")
        elif np.isclose(minimum, maximum):
            patterns.append("comparable")
        elif np.isclose(value, minimum):
            patterns.append("lower")
        elif np.isclose(value, maximum):
            patterns.append("higher")
        else:
            patterns.append("intermediate")
    return patterns


def get_module_clusters(
    db: Session,
    user_id: int,
    *,
    module_frame: pd.DataFrame | None = None,
) -> KMeansResponse:
    """Groupe les modules actuels, sans écrire ni réutiliser de centroïdes anciens."""
    if module_frame is None:
        module_frame = build_module_feature_frame(db, user_id)
    eligible, _ = get_model_feature_matrix(module_frame, minimum_assessments=2)
    outcome = train_kmeans(module_frame)
    has_study_sessions = bool((eligible["study_session_count"] > 0).any())
    if outcome.artifact is None:
        reason: ClusterReason
        if not bool(module_frame["average_score"].notna().any()):
            reason = "no_grades"
        elif outcome.training_sample_count < 3:
            reason = "insufficient_modules"
        else:
            reason = "insufficient_variety"
        return KMeansResponse(
            available=False,
            model_name=MODEL_NAMES["kmeans"],
            training_sample_count=outcome.training_sample_count,
            cluster_count=None,
            modules=[],
            profiles=[],
            explanation=outcome.message,
            data_source=DATA_SOURCE,
            reason=reason,
            has_study_sessions=has_study_sessions,
        )

    bundle = outcome.artifact
    model = bundle["estimator"]
    raw_centers = bundle["scaler"].inverse_transform(model.cluster_centers_)
    profiles: list[ClusterProfile] = []
    for cluster_id, (center, study_pattern) in enumerate(
        zip(raw_centers, _study_patterns(raw_centers), strict=True)
    ):
        average, trend, minutes, assessments, deviation = map(float, center)
        performance = _cluster_performance(average, trend)
        profiles.append(
            ClusterProfile(
                cluster_id=cluster_id,
                interpretation=f"{_PERFORMANCE_LABELS[performance]} ; {_STUDY_LABELS[study_pattern]}.",
                average_score=round(average, 2),
                trend=round(trend, 2),
                total_study_minutes=round(minutes, 2),
                assessment_count=round(assessments, 2),
                score_std=round(deviation, 2),
                performance=performance,
                study_pattern=study_pattern,
            )
        )

    modules = [
        ModuleCluster(
            module_id=int(row.module_id),
            module_name=str(row.module_name),
            cluster_id=int(cluster_id),
            interpretation=profiles[int(cluster_id)].interpretation,
        )
        for row, cluster_id in zip(
            eligible.itertuples(index=False), model.labels_, strict=True
        )
    ]
    return KMeansResponse(
        available=True,
        model_name=MODEL_NAMES["kmeans"],
        training_sample_count=outcome.training_sample_count,
        cluster_count=int(model.n_clusters),
        metrics=outcome.metrics,
        modules=modules,
        profiles=profiles,
        explanation=(
            "Groupes descriptifs calculés sur les modules actuels du compte. "
            "Le profil décrit les notes et les séances enregistrées, "
            "pas les capacités de l'étudiant."
        ),
        data_source=DATA_SOURCE,
        has_study_sessions=has_study_sessions,
    )


def get_ai_insights(db: Session, user_id: int) -> AIInsightsResponse:
    """Assemble les sorties disponibles et rappelle leurs limites."""
    module_frame = build_module_feature_frame(db, user_id)
    clusters = get_module_clusters(db, user_id, module_frame=module_frame)
    status = get_ai_status(db, user_id, clusters=clusters)
    decision_tree = get_decision_tree_predictions(db, user_id)
    observations = [
        ModuleObservation(
            module_id=int(row.module_id),
            module_name=str(row.module_name),
            average_score=float(row.average_score) if pd.notna(row.average_score) else None,
            trend=float(row.trend) if pd.notna(row.trend) else None,
            total_study_minutes=int(row.total_study_minutes),
            study_session_count=int(row.study_session_count),
            recent_scores=list(row.recent_scores),
        )
        for row in module_frame.itertuples(index=False)
    ]
    predictions = [
        predict_module_score(db, observation.module_id, user_id)
        for observation in observations
    ]
    return AIInsightsResponse(
        data_source=status.data_source,
        models=status,
        decision_tree=decision_tree,
        linear_regression=status.linear_regression,
        regression_predictions=predictions,
        clusters=clusters,
        module_observations=observations,
        limitations=(
            [*_SHR_TREE_LIMITS, *_LIMITATIONS[1:]]
            if decision_tree.label_source == SHARED_TREE_LABEL_SOURCE
            else list(_LIMITATIONS)
        ),
    )
