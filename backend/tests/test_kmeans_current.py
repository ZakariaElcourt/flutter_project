
"""Test du regroupement réel via FastAPI et SQLite temporaires."""

from datetime import date

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import delete
from sqlalchemy.orm import Session, sessionmaker

from app.ml.prediction import ml_service
from app.models import Assessment
from tests.auth_test_utils import authenticated_headers
from tests.test_ai import (  # Les fixtures enregistrent des dépendances isolées.
    _create_assessments,
    _create_module,
    client,
    test_database,
)


def _six_modules(client: TestClient) -> dict[str, int]:
    rows = [
        ("Algorithmique", [6, 8], 40),
        ("Réseaux", [7, 9], 45),
        ("Bases de données", [12, 12], 100),
        ("Vision artificielle", [12, 13], 110),
        ("Développement mobile", [16, 18], 180),
        ("Intelligence artificielle", [17, 19], 210),
    ]
    ids = {}
    for i, (name, scores, minutes) in enumerate(rows):
        module_id = _create_module(client, name, f"PROFILE-{i}")
        _create_assessments(client, module_id, scores, study_duration=0)
        response = client.post(
            "/study-sessions/",
            json={
                "module_id": module_id,
                "title": "Séance synthétique",
                "session_date": str(date(2026, 1, 20)),
                "duration_minutes": minutes,
            },
        )
        assert response.status_code == 201, response.text
        ids[name] = module_id
    return ids


def test_descriptive_groups_are_fitted_from_current_account_and_serialized(
    client: TestClient, test_database: sessionmaker[Session]
) -> None:
    ids = _six_modules(client)
    other_client = TestClient(client.app)
    try:
        other_client.headers.update(authenticated_headers(
            test_database, email="other-kmeans@example.test",
        ))
        other_id = _create_module(other_client, "Autre compte", "PROFILE-0")
        _create_assessments(other_client, other_id, [0, 20])
        other = other_client.get("/ai/insights").json()
    finally:
        other_client.close()

    assert other["clusters"]["reason"] == "insufficient_modules"
    assert other["clusters"]["training_sample_count"] == 1
    assert {m["module_id"] for m in other["module_observations"]} == {other_id}
    response = client.get("/ai/insights")
    assert response.status_code == 200, response.text
    payload = response.json()
    groups = payload["clusters"]
    assert groups == client.get("/ai/clusters").json()
    assert groups == client.get("/ai/clusters").json()
    assert payload["models"]["kmeans"]["trained"] is True
    assert payload["models"]["kmeans"]["last_trained_at"] is None
    assert not ml_service.MODEL_DIR.exists()
    assert groups["available"] and groups["has_study_sessions"]
    assert groups["reason"] is None
    assert groups["training_sample_count"] == 6
    assert groups["cluster_count"] == 3
    assert groups["metrics"]["inertia"] == pytest.approx(1.9089937039)
    assert groups["metrics"]["silhouette_score"] == pytest.approx(0.7162272494)
    assert {m["module_id"] for m in groups["modules"]} == set(ids.values())
    profiles = {p["performance"]: p for p in groups["profiles"]}
    assert len(profiles) == 3
    by_group = {
        performance: {m["module_name"] for m in groups["modules"]
                      if m["cluster_id"] == profile["cluster_id"]}
        for performance, profile in profiles.items()
    }
    assert by_group == {
        "needs_review": {"Algorithmique", "Réseaux"},
        "consolidate": {"Bases de données", "Vision artificielle"},
        "solid": {"Développement mobile", "Intelligence artificielle"},
    }
    for key, average, trend, minutes, deviations, pattern in (
        ("needs_review", 7.5, 2, 42.5, 1, "lower"),
        ("consolidate", 12.25, 0.5, 105, 0.25, "intermediate"),
        ("solid", 17.5, 2, 195, 1, "higher"),
    ):
        profile = profiles[key]
        assert (profile["average_score"], profile["trend"],
                profile["total_study_minutes"], profile["assessment_count"],
                profile["score_std"], profile["study_pattern"]) == (
            average, trend, minutes, 2, deviations, pattern,
        )
    observed = {m["module_name"]: m for m in payload["module_observations"]}
    assert observed["Algorithmique"]["recent_scores"] == [6, 8]
    assert observed["Algorithmique"]["trend"] == 2
    assert observed["Algorithmique"]["total_study_minutes"] == 40
    assert observed["Algorithmique"]["study_session_count"] == 1


def test_stale_artifact_does_not_make_groups_available(
    client: TestClient, test_database: sessionmaker[Session]
) -> None:
    _six_modules(client)
    assert client.post("/ai/train").json()["kmeans"]["trained_this_run"]
    artifact = next(ml_service.MODEL_DIR.rglob("kmeans.joblib"))
    existing = artifact.read_bytes()
    with test_database() as db:
        db.execute(delete(Assessment))
        db.commit()

    result = client.get("/ai/clusters").json()
    assert not result["available"]
    assert result["reason"] == "no_grades"
    assert result["training_sample_count"] == 0
    assert result["profiles"] == result["modules"] == []
    assert result["metrics"] == {}
    status = client.get("/ai/status").json()["kmeans"]
    assert not status["trained"] and not status["available"]
    assert status["last_trained_at"] is not None  # Archives conservées.
    assert not client.post("/ai/train").json()["kmeans"]["available"]
    assert artifact.read_bytes() == existing


def test_identical_modules_and_absent_sessions_are_not_invented(client: TestClient) -> None:
    for i in range(3):
        module_id = _create_module(client, f"Module {i}", f"SAME-{i}")
        _create_assessments(client, module_id, [10, 12], study_duration=0)

    result = client.get("/ai/clusters").json()
    assert result["reason"] == "insufficient_variety"
    assert not result["available"] and not result["has_study_sessions"]
    assert result["metrics"] == {}
    module_id = _create_module(client, "Module distinct", "DIFFERENT")
    _create_assessments(client, module_id, [15, 17], study_duration=0)
    result = client.get("/ai/clusters").json()
    assert result["available"] and not result["has_study_sessions"]
    assert result["cluster_count"] == 2
    assert {p["study_pattern"] for p in result["profiles"]} == {"unrecorded"}
