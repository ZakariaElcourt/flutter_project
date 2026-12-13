"""Tests de l'API ML isolés de la base learning.db et des artefacts réels."""

from collections.abc import Iterator
from datetime import date
from pathlib import Path

import joblib
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import URL, create_engine, select
from sqlalchemy.orm import Session, sessionmaker

from app.database.base import Base
from app.database.connection import get_db
from app.main import app
from app.ml.prediction import ml_service
from app.ml.preprocessing.data_preprocessor import (
    build_module_feature_frame,
    build_regression_dataset,
)
from app.models import User
from tests.auth_test_utils import authenticated_headers


@pytest.fixture
def test_database(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> Iterator[sessionmaker[Session]]:
    """Fournit une base et un répertoire de modèles temporaires."""
    database_path = tmp_path / "ai_test.db"
    engine = create_engine(
        URL.create("sqlite", database=str(database_path)),
        connect_args={"check_same_thread": False},
    )
    Base.metadata.create_all(bind=engine)
    test_session_factory = sessionmaker(
        bind=engine,
        autoflush=False,
        autocommit=False,
    )
    monkeypatch.setattr(ml_service, "MODEL_DIR", tmp_path / "saved_models")
    monkeypatch.setattr(ml_service, "SHARED_REGRESSION_PATH", tmp_path / "absent.json")
    monkeypatch.setattr(ml_service, "SHARED_TREE_PATH", tmp_path / "absent-tree.json")

    def override_get_db() -> Iterator[Session]:
        database = test_session_factory()
        try:
            yield database
        finally:
            database.close()

    app.dependency_overrides[get_db] = override_get_db
    try:
        yield test_session_factory
    finally:
        app.dependency_overrides.pop(get_db, None)
        engine.dispose()


@pytest.fixture
def client(test_database: sessionmaker[Session]) -> Iterator[TestClient]:
    """Construit un client sans démarrer le lifespan sur la base de production."""
    yield TestClient(app, headers=authenticated_headers(test_database))


@pytest.fixture
def db_session(
    test_database: sessionmaker[Session],
) -> Iterator[Session]:
    database = test_database()
    try:
        yield database
    finally:
        database.close()


def _create_module(client: TestClient, name: str, code: str) -> int:
    response = client.post(
        "/modules/",
        json={"name": name, "code": code, "coefficient": 1},
    )
    assert response.status_code == 201
    return response.json()["id"]


def _create_assessments(
    client: TestClient,
    module_id: int,
    scores: list[float],
    *,
    study_duration: int = 30,
) -> None:
    for day, score in enumerate(scores, start=1):
        response = client.post(
            "/assessments/",
            json={
                "module_id": module_id,
                "title": f"Évaluation {day}",
                "score": score,
                "assessment_date": f"2026-01-{day:02d}",
                "study_duration": study_duration,
            },
        )
        assert response.status_code == 201


def _create_three_profiles(client: TestClient) -> list[int]:
    profiles = [
        ("Faible", "AI-HIGH", [6, 8]),
        ("Moyen", "AI-MEDIUM", [10, 11]),
        ("Bon", "AI-LOW", [16, 17]),
    ]
    module_ids = []
    for name, code, scores in profiles:
        module_id = _create_module(client, name, code)
        _create_assessments(client, module_id, scores)
        module_ids.append(module_id)
    return module_ids


def test_empty_database_returns_explanatory_unavailable_models(
    client: TestClient,
) -> None:
    status = client.get("/ai/status")
    training = client.post("/ai/train")
    tree = client.get("/ai/decision-tree")
    clusters = client.get("/ai/clusters")
    insights = client.get("/ai/insights")

    assert status.status_code == 200
    assert all(
        not status.json()[model]["available"]
        for model in ("decision_tree", "linear_regression", "kmeans")
    )
    assert training.status_code == 200
    assert all(
        not training.json()[model]["trained_this_run"]
        for model in ("decision_tree", "linear_regression", "kmeans")
    )
    assert "Au moins trois modules" in training.json()["decision_tree"]["message"]
    assert tree.status_code == 200
    assert tree.json()["available"] is False
    assert clusters.status_code == 200
    assert clusters.json()["available"] is False
    assert insights.status_code == 200
    assert insights.json()["regression_predictions"] == []
    assert insights.json()["decision_tree"]["classifications"] == []
    assert insights.json()["clusters"]["modules"] == []


def test_ml_study_time_feature_counts_assessment_and_manual_sessions(
    client: TestClient,
    db_session: Session,
) -> None:
    module_id = _create_module(client, "Module avec séances", "AI-SESSION-TIME")
    _create_assessments(client, module_id, [10, 12])

    created_session = client.post(
        "/study-sessions/",
        json={
            "module_id": module_id,
            "title": "Séance réelle",
            "session_date": "2026-02-01",
            "duration_minutes": 75,
        },
    )
    feature_frame = build_module_feature_frame(db_session, user_id=1)

    assert created_session.status_code == 201
    module_features = feature_frame.loc[
        feature_frame["module_id"] == module_id
    ].iloc[0]
    assert module_features["total_study_minutes"] == 135


def test_kmeans_requires_enough_distinct_modules(
    client: TestClient,
) -> None:
    module_a = _create_module(client, "Module A", "AI-KM-A")
    module_b = _create_module(client, "Module B", "AI-KM-B")
    _create_assessments(client, module_a, [5, 8])
    _create_assessments(client, module_b, [13, 16])

    response = client.post("/ai/train", params={"n_clusters": 3})

    assert response.status_code == 200
    result = response.json()["kmeans"]
    assert result["trained_this_run"] is False
    assert result["training_sample_count"] == 2
    assert "au moins 3 modules" in result["message"]


def test_prediction_without_sufficient_module_history_is_explanatory(
    client: TestClient,
) -> None:
    module_id = _create_module(client, "Historique court", "AI-REG-SHORT")
    _create_assessments(client, module_id, [12])

    response = client.get(f"/ai/predict/{module_id}")

    assert response.status_code == 200
    assert response.json()["prediction_available"] is False
    assert response.json()["predicted_score"] is None
    assert "au moins deux évaluations" in response.json()["explanation"]


def test_decision_tree_trains_with_rule_derived_labels(
    client: TestClient,
) -> None:
    module_ids = _create_three_profiles(client)

    training = client.post("/ai/train")
    classification = client.get("/ai/decision-tree")

    assert training.status_code == 200
    tree_result = training.json()["decision_tree"]
    assert tree_result["trained_this_run"] is True
    assert tree_result["training_sample_count"] == 3
    assert "pas des annotations indépendantes" in tree_result["methodology"]
    assert "training_rule_label_agreement" in tree_result["metrics"]
    assert classification.status_code == 200
    assert classification.json()["available"] is True
    assert classification.json()["label_source"] == "provisional_pedagogical_rules"
    assert {
        item["module_id"] for item in classification.json()["classifications"]
    } == set(module_ids)
    assert classification.json()["feature_importances"]


def test_kmeans_trains_and_interprets_centroids_not_cluster_numbers(
    client: TestClient,
) -> None:
    module_ids = _create_three_profiles(client)

    training = client.post("/ai/train", params={"n_clusters": 3})
    clusters = client.get("/ai/clusters")

    assert training.status_code == 200
    assert training.json()["kmeans"]["trained_this_run"] is True
    assert training.json()["kmeans"]["training_sample_count"] == 3
    assert clusters.status_code == 200
    result = clusters.json()
    assert result["available"] is True
    assert result["cluster_count"] == 2
    assert {item["module_id"] for item in result["modules"]} == set(module_ids)
    assert len(result["profiles"]) == 2
    assert all(profile["interpretation"] for profile in result["profiles"])


def test_regression_prediction_is_bounded_and_saved_model_loads(
    client: TestClient,
) -> None:
    module_id = _create_module(client, "Progression", "AI-REG-TRAIN")
    _create_assessments(client, module_id, [5, 10, 15, 20, 20])

    training = client.post("/ai/train")
    status = client.get("/ai/status")
    prediction = client.get(f"/ai/predict/{module_id}")

    assert training.status_code == 200
    regression_result = training.json()["linear_regression"]
    assert regression_result["trained_this_run"] is True
    assert regression_result["training_sample_count"] == 4
    assert {
        "chronological_validation_mae",
        "chronological_validation_rmse",
    }.issubset(regression_result["metrics"])
    assert status.json()["linear_regression"]["available"] is True
    assert status.json()["linear_regression"]["last_trained_at"] is not None
    assert prediction.status_code == 200
    result = prediction.json()
    assert result["prediction_available"] is True
    assert 0 <= result["predicted_score"] <= 20
    assert result["evaluation_metrics"]["chronological_validation_samples"] >= 1


def test_regression_features_never_include_their_target_or_future_scores(
    client: TestClient,
    db_session: Session,
) -> None:
    module_id = _create_module(client, "Chronologie", "AI-REG-TIME")
    _create_assessments(client, module_id, [3, 20, 17])

    dataset = build_regression_dataset(db_session, user_id=1)

    assert dataset.targets.tolist() == [20, 17]
    assert dataset.features.iloc[0]["previous_score"] == 3
    assert dataset.features.iloc[0]["previous_average"] == 3
    assert dataset.features.iloc[1]["previous_score"] == 20
    assert dataset.features.iloc[1]["previous_average"] == 11.5
    assert dataset.target_dates == (date(2026, 1, 2), date(2026, 1, 3))


def test_untrained_models_and_missing_module_do_not_raise_server_errors(
    client: TestClient,
) -> None:
    module_id = _create_module(client, "Module sans modèle", "AI-NO-MODEL")
    _create_assessments(client, module_id, [12, 14])

    tree = client.get("/ai/decision-tree")
    prediction = client.get(f"/ai/predict/{module_id}")
    clusters = client.get("/ai/clusters")
    missing_module = client.get("/ai/predict/999")

    assert tree.status_code == 200
    assert tree.json()["available"] is False
    assert prediction.status_code == 200
    assert prediction.json()["prediction_available"] is False
    assert "Aucun modèle" in prediction.json()["explanation"]
    assert clusters.status_code == 200
    assert clusters.json()["available"] is False
    assert missing_module.status_code == 404


def test_insights_include_model_outputs_provenance_and_limitations(
    client: TestClient,
) -> None:
    module_ids = _create_three_profiles(client)
    client.post("/ai/train")

    response = client.get("/ai/insights")

    assert response.status_code == 200
    data = response.json()
    assert "SQLite" in data["data_source"]
    assert data["decision_tree"]["classifications"]
    assert data["clusters"]["modules"]
    assert data["linear_regression"]["model_name"] == "Linear Regression"
    assert len(data["regression_predictions"]) == len(module_ids)
    assert len(data["limitations"]) >= 3


def test_ai_routes_are_registered_in_openapi(client: TestClient) -> None:
    paths = client.get("/openapi.json").json()["paths"]

    assert "/ai/train" in paths
    assert "/ai/status" in paths
    assert "/ai/decision-tree" in paths
    assert "/ai/predict/{module_id}" in paths
    assert "/ai/clusters" in paths
    assert "/ai/insights" in paths

@pytest.mark.parametrize("file_is_valid", [True, False])
def test_shared_oulad_fallback_preserves_api_contract(
    client: TestClient, tmp_path: Path, monkeypatch: pytest.MonkeyPatch, file_is_valid: bool
) -> None:
    path = tmp_path / "oulad.json"
    source = Path(ml_service.__file__).resolve().parents[1] / "pretrained" / "oulad_next_grade.json"
    path.write_bytes(source.read_bytes() if file_is_valid else b'{"bad": true}')
    monkeypatch.setattr(ml_service, "SHARED_REGRESSION_PATH", path)
    module_id = _create_module(client, "Module OULAD test", "OULAD-TEST")
    _create_assessments(client, module_id, [12])
    short_history = client.get(f"/ai/predict/{module_id}").json()
    assert not short_history["prediction_available"]

    complete_id = _create_module(client, "Module complet OULAD test", "OULAD-FULL")
    _create_assessments(client, complete_id, [12, 16])
    status_response = client.get("/ai/status")
    prediction_response = client.get(f"/ai/predict/{complete_id}")
    assert status_response.status_code == prediction_response.status_code == 200
    status = status_response.json()["linear_regression"]
    prediction = prediction_response.json()
    assert status["available"] is file_is_valid
    assert prediction["prediction_available"] is file_is_valid
    if file_is_valid:
        assert prediction["predicted_score"] == 14.71
        assert "OULAD" in prediction["data_source"]
        assert prediction["evaluation_metrics"]["oulad_held_out_students_mae"] == pytest.approx(2.548, abs=0.001)
        assert status["training_sample_count"] == 78105
    else:
        assert prediction["predicted_score"] is None


def test_shared_oulad_does_not_override_personal_model(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    path = Path(ml_service.__file__).resolve().parents[1] / "pretrained" / "oulad_next_grade.json"
    monkeypatch.setattr(ml_service, "SHARED_REGRESSION_PATH", path)
    module_id = _create_module(client, "Modèle personnel", "PERSONAL")
    _create_assessments(client, module_id, [12, 16])

    class PersonalEstimator:
        def predict(self, _features):
            return [17.25]

    original = ml_service._load_model
    def load_personal(model_key, user_id):
        if model_key != "linear_regression":
            return original(model_key, user_id)
        return {
            "artifact": {
                "estimator": PersonalEstimator(),
                "feature_columns": [
                    "assessment_number", "previous_score", "previous_average"
                ],
            },
            "metadata": {"training_sample_count": 11},
        }

    monkeypatch.setattr(ml_service, "_load_model", load_personal)
    response = client.get(f"/ai/predict/{module_id}")
    assert response.status_code == 200
    assert response.json()["predicted_score"] == 17.25
    assert "OULAD" not in response.json()["data_source"]

def test_shared_oulad_tree_uses_only_first_two_grades_and_owner(
    client: TestClient, test_database: sessionmaker[Session], monkeypatch: pytest.MonkeyPatch
) -> None:
    path = Path(ml_service.__file__).resolve().parents[1] / "pretrained" / "oulad_first_two_tree.json"
    monkeypatch.setattr(ml_service, "SHARED_TREE_PATH", path)
    low = _create_module(client, "Faibles premières notes", "TREE-LOW")
    high = _create_module(client, "Bonnes premières notes", "TREE-HIGH")
    one_grade = _create_module(client, "Une seule note", "TREE-ONE")
    other_client = TestClient(client.app)
    try:
        other_client.headers.update(authenticated_headers(test_database, email="other-tree@example.test"))
        other = _create_module(other_client, "Autre étudiant", "TREE-LOW")
        _create_assessments(other_client, other, [9, 11])
    finally:
        other_client.close()
    _create_assessments(client, low, [8, 10, 20])
    _create_assessments(client, high, [16, 18, 0])
    _create_assessments(client, one_grade, [7])
    status = client.get("/ai/status")
    tree = client.get("/ai/decision-tree")
    insights = client.get("/ai/insights")
    assert status.status_code == tree.status_code == insights.status_code == 200
    assert status.json()["decision_tree"]["model_name"] == ml_service.SHARED_TREE_NAME
    result = tree.json()
    assert result["label_source"] == "oulad_first_two_grades"
    assert insights.json()["decision_tree"]["classifications"] == result["classifications"]
    assert {row["module_id"]: row["predicted_priority"] for row in result["classifications"]} == {
        low: "HIGH", high: "LOW",
    }


def test_invalid_shared_oulad_tree_is_unavailable(
    client: TestClient, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    path = tmp_path / "invalid-tree.json"
    path.write_text('{"threshold": "broken"}', encoding="utf-8")
    monkeypatch.setattr(ml_service, "SHARED_TREE_PATH", path)
    assert not client.get("/ai/status").json()["decision_tree"]["available"]
    assert not client.get("/ai/decision-tree").json()["available"]

@pytest.mark.parametrize("bad_artifact", ["unreadable", "invalid_schema", "incompatible"])
def test_bad_personal_artifacts_use_shared_without_affecting_other_accounts(
    client: TestClient,
    test_database: sessionmaker[Session],
    monkeypatch: pytest.MonkeyPatch,
    bad_artifact: str,
) -> None:
    pretrained = Path(ml_service.__file__).resolve().parents[1] / "pretrained"
    monkeypatch.setattr(
        ml_service, "SHARED_REGRESSION_PATH", pretrained / "oulad_next_grade.json"
    )
    monkeypatch.setattr(
        ml_service, "SHARED_TREE_PATH", pretrained / "oulad_first_two_tree.json"
    )
    ids = _create_three_profiles(client)
    with test_database() as session:
        owner_id = session.scalar(select(User.id).where(User.email == "owner@example.test"))
    assert owner_id is not None

    originals = {}
    for model_key in ("decision_tree", "linear_regression"):
        archive = ml_service._model_path(model_key, owner_id)
        archive.parent.mkdir(parents=True, exist_ok=True)
        if bad_artifact == "unreadable":
            archive.write_bytes(b"not a joblib file")
        elif bad_artifact == "invalid_schema":
            joblib.dump({"artifact": None}, archive)
        else:
            joblib.dump({"artifact": object(), "metadata": {}}, archive)
        originals[archive] = archive.read_bytes()


    other = TestClient(client.app, headers=authenticated_headers(
        test_database, email="fallback-peer@example.test"
    ))
    try:
        peer_ids = _create_three_profiles(other)
        assert other.post("/ai/train").json()["decision_tree"]["trained_this_run"]
        expected = [
            ("/ai/status", client.get("/ai/status")),
            ("/ai/decision-tree", client.get("/ai/decision-tree")),
            (f"/ai/predict/{ids[0]}", client.get(f"/ai/predict/{ids[0]}")),
            ("/ai/insights", client.get("/ai/insights")),
        ]
        assert all(result.status_code == 200 for _, result in expected)
        status, tree, prediction, insights = (r.json() for _, r in expected)
        assert status["decision_tree"]["model_name"] == ml_service.SHARED_TREE_NAME
        assert status["linear_regression"]["model_name"] == ml_service.SHARED_REGRESSION_NAME
        assert tree["model_name"] == ml_service.SHARED_TREE_NAME
        assert {row["module_id"] for row in tree["classifications"]} == set(ids)
        assert prediction["prediction_available"]
        assert prediction["model_name"] == ml_service.SHARED_REGRESSION_NAME
        assert insights["clusters"]["available"]
        assert insights["decision_tree"] == tree
        assert insights["regression_predictions"][0]["data_source"] == prediction["data_source"]
        assert other.get("/ai/status").json()["decision_tree"]["model_name"] != ml_service.SHARED_TREE_NAME
        assert {row["module_id"] for row in other.get("/ai/decision-tree").json()["classifications"]} == set(peer_ids)
        assert other.get(f"/ai/predict/{ids[0]}").status_code == 404
        assert all(path.read_bytes() == content for path, content in originals.items())
    finally:
        other.close()


def test_unreadable_artifacts_without_shared_do_not_invent_results(client: TestClient) -> None:
    ids = _create_three_profiles(client)
    # Only the temporary model folder is patched by the test fixture.
    assert client.post("/ai/train").status_code == 200
    for model_key in ("decision_tree", "linear_regression"):
        matches = list(ml_service.MODEL_DIR.glob(f"*/{ml_service.MODEL_FILENAMES[model_key]}"))
        if matches:
            assert len(matches) == 1
            matches[0].write_bytes(b"not a joblib file")
        else:
            owner_dirs = list(ml_service.MODEL_DIR.iterdir())
            assert len(owner_dirs) == 1
            (owner_dirs[0] / ml_service.MODEL_FILENAMES[model_key]).write_bytes(
                b"not a joblib file"
            )
    response = client.get("/ai/insights")
    assert response.status_code == 200
    insights = response.json()
    assert not insights["models"]["decision_tree"]["available"]
    assert not insights["models"]["linear_regression"]["available"]
    assert insights["decision_tree"]["classifications"] == []
    assert insights["clusters"]["available"]
    assert len(insights["regression_predictions"]) == len(ids)
    assert all(
        not item["prediction_available"] and item["predicted_score"] is None
        for item in insights["regression_predictions"]
    )
