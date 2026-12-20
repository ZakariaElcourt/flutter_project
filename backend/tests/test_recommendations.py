"""Tests de l'API de recommandations sur une base SQLite temporaire."""

from collections.abc import Iterator
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import URL, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database.base import Base
from app.database.connection import get_db
from app.main import app
from tests.auth_test_utils import authenticated_headers


@pytest.fixture
def client(tmp_path: Path) -> Iterator[TestClient]:
    """Utilise une base de test séparée de learning.db."""
    test_database = tmp_path / "recommendations_test.db"
    test_engine = create_engine(
        URL.create("sqlite", database=str(test_database)),
        connect_args={"check_same_thread": False},
    )
    Base.metadata.create_all(bind=test_engine)
    test_session_factory = sessionmaker(
        bind=test_engine,
        autoflush=False,
        autocommit=False,
    )

    def override_get_db() -> Iterator[Session]:
        database = test_session_factory()
        try:
            yield database
        finally:
            database.close()

    app.dependency_overrides[get_db] = override_get_db
    try:
        yield TestClient(app, headers=authenticated_headers(test_session_factory))
    finally:
        app.dependency_overrides.pop(get_db, None)
        test_engine.dispose()


def _create_module(
    client: TestClient,
    *,
    name: str,
    code: str,
) -> int:
    response = client.post(
        "/modules/",
        json={"name": name, "code": code, "coefficient": 1},
    )
    assert response.status_code == 201
    return response.json()["id"]


def _create_assessment(
    client: TestClient,
    *,
    module_id: int,
    score: float,
    assessment_date: str,
) -> None:
    response = client.post(
        "/assessments/",
        json={
            "module_id": module_id,
            "title": f"Évaluation {assessment_date}",
            "score": score,
            "assessment_date": assessment_date,
            "study_duration": 30,
        },
    )
    assert response.status_code == 201


def test_empty_database_returns_no_recommendations(client: TestClient) -> None:
    response = client.get("/recommendations/")

    assert response.status_code == 200
    assert response.json() == {
        "recommendations": [],
        "summary": {
            "total_recommendations": 0,
            "high_priority_count": 0,
            "medium_priority_count": 0,
            "low_priority_count": 0,
            "info_count": 0,
        },
    }


def test_module_without_assessments_gets_insufficient_data_recommendation(
    client: TestClient,
) -> None:
    module_id = _create_module(client, name="Sans notes", code="REC-EMPTY")

    response = client.get(f"/recommendations/{module_id}")

    assert response.status_code == 200
    recommendation = response.json()["recommendations"][0]
    assert recommendation["priority"] == "INFO"
    assert recommendation["category"] == "INSUFFICIENT_DATA"
    assert recommendation["average"] is None
    assert recommendation["trend"] is None


def test_average_below_ten_gets_high_priority(client: TestClient) -> None:
    module_id = _create_module(client, name="Module faible", code="REC-HIGH")
    _create_assessment(
        client,
        module_id=module_id,
        score=9,
        assessment_date="2026-01-01",
    )

    recommendation = client.get("/recommendations/").json()["recommendations"][0]

    assert recommendation["priority"] == "HIGH"
    assert recommendation["category"] == "PERFORMANCE"
    assert recommendation["average"] == 9


@pytest.mark.parametrize(
    "score,priority",
    [(0, "HIGH"), (9.99, "HIGH"), (10, "HIGH"), (11, "HIGH"),
     (11.99, "HIGH"), (12, "INFO"), (12.01, "INFO"), (20, "INFO")],
)
def test_priority_at_pass_mark(
    client: TestClient, score: float, priority: str,
) -> None:
    module_id = _create_module(client, name="Module moyen", code="REC-MED")
    _create_assessment(
        client,
        module_id=module_id,
        score=score,
        assessment_date="2026-01-01",
    )

    recommendation = client.get("/recommendations/").json()["recommendations"][0]

    assert recommendation["priority"] == priority
    assert recommendation["average"] == score
    assert ("BELOW_TWELVE" in recommendation["reason_codes"]) == (score < 12)
    assert ("12/20" in " ".join(recommendation["reasons"])) == (score < 12)
    assert client.get("/modules/").json()[0]["average"] == score
    for route in ("/dashboard/", "/statistics/"):
        data = client.get(route).json()
        assert data["overall_average"] == score
        assert data["modules"][0]["average"] == score


@pytest.mark.parametrize(
    ("scores", "priority"),
    [
        ([13, 12], "MEDIUM"),
        ([15, 12], "HIGH"),
        ([20, 19], "MEDIUM"),
        ([20, 17], "HIGH"),
    ],
)
def test_negative_trend_gets_priority_based_on_decline(
    client: TestClient,
    scores: list[int],
    priority: str,
) -> None:
    module_id = _create_module(client, name="Module en baisse", code="REC-DOWN")
    for day, score in enumerate(scores, start=1):
        _create_assessment(
            client,
            module_id=module_id,
            score=score,
            assessment_date=f"2026-01-{day:02d}",
        )

    recommendation = client.get("/recommendations/").json()["recommendations"][0]

    assert recommendation["priority"] == priority
    assert recommendation["category"] == "DECLINE"
    assert recommendation["trend"] == scores[-1] - scores[-2]


def test_positive_results_get_low_priority_recommendation(
    client: TestClient,
) -> None:
    module_id = _create_module(client, name="Module en progrès", code="REC-PROG")
    _create_assessment(
        client,
        module_id=module_id,
        score=14,
        assessment_date="2026-01-01",
    )
    _create_assessment(
        client,
        module_id=module_id,
        score=16,
        assessment_date="2026-01-02",
    )

    recommendation = client.get("/recommendations/").json()["recommendations"][0]

    assert recommendation["priority"] == "LOW"
    assert recommendation["category"] == "PROGRESS"
    assert recommendation["average"] == 15
    assert recommendation["trend"] == 2


def test_single_assessment_does_not_invent_a_trend(client: TestClient) -> None:
    module_id = _create_module(client, name="Module récent", code="REC-ONE")
    _create_assessment(
        client,
        module_id=module_id,
        score=13,
        assessment_date="2026-01-01",
    )

    recommendation = client.get("/recommendations/").json()["recommendations"][0]

    assert recommendation["trend"] is None
    assert recommendation["category"] == "INSUFFICIENT_DATA"
    assert any("Une seule évaluation" in reason for reason in recommendation["reasons"])


def test_multiple_rules_are_combined_into_one_recommendation(
    client: TestClient,
) -> None:
    module_id = _create_module(client, name="Module en difficulté", code="REC-MIX")
    for day, score in enumerate([8, 4], start=1):
        _create_assessment(
            client,
            module_id=module_id,
            score=score,
            assessment_date=f"2026-01-{day:02d}",
        )

    recommendations = client.get("/recommendations/").json()["recommendations"]

    assert len(recommendations) == 1
    assert recommendations[0]["priority"] == "HIGH"
    assert recommendations[0]["category"] == "DECLINE"
    assert len(recommendations[0]["reasons"]) == 2


def test_summary_counts_priorities_and_recommendations_are_sorted(
    client: TestClient,
) -> None:
    empty_module = _create_module(client, name="Sans note", code="REC-SUM-INFO")
    medium_module = _create_module(client, name="Moyen", code="REC-SUM-MED")
    high_module = _create_module(client, name="Faible", code="REC-SUM-HIGH")
    progress_module = _create_module(client, name="Bon", code="REC-SUM-LOW")
    _create_assessment(
        client,
        module_id=medium_module,
        score=13,
        assessment_date="2026-01-01",
    )
    _create_assessment(client, module_id=medium_module, score=12, assessment_date="2026-01-02")
    _create_assessment(
        client,
        module_id=high_module,
        score=9,
        assessment_date="2026-01-01",
    )
    for day, score in enumerate([14, 16], start=1):
        _create_assessment(
            client,
            module_id=progress_module,
            score=score,
            assessment_date=f"2026-01-{day:02d}",
        )

    data = client.get("/recommendations/").json()

    assert [item["priority"] for item in data["recommendations"]] == [
        "HIGH",
        "MEDIUM",
        "LOW",
        "INFO",
    ]
    assert data["summary"] == {
        "total_recommendations": 4,
        "high_priority_count": 1,
        "medium_priority_count": 1,
        "low_priority_count": 1,
        "info_count": 1,
    }
    assert empty_module in [
        item["id"]
        for item in data["recommendations"]
        if item["priority"] == "INFO"
    ]


def test_module_filter_and_module_endpoint(client: TestClient) -> None:
    first_module = _create_module(client, name="Premier", code="REC-FILTER-A")
    second_module = _create_module(client, name="Second", code="REC-FILTER-B")
    _create_assessment(
        client,
        module_id=first_module,
        score=9,
        assessment_date="2026-01-01",
    )
    _create_assessment(
        client,
        module_id=second_module,
        score=11,
        assessment_date="2026-01-01",
    )

    filtered = client.get("/recommendations/", params={"module_id": second_module})
    detail = client.get(f"/recommendations/{first_module}")

    assert filtered.status_code == 200
    assert [item["id"] for item in filtered.json()["recommendations"]] == [
        second_module
    ]
    assert detail.status_code == 200
    assert [item["id"] for item in detail.json()["recommendations"]] == [
        first_module
    ]


def test_missing_module_returns_404(client: TestClient) -> None:
    assert client.get("/recommendations/999").status_code == 404
    assert (
        client.get("/recommendations/", params={"module_id": 999}).status_code
        == 404
    )


def test_recommendation_period_is_inclusive_and_validated(client: TestClient) -> None:
    module_id = _create_module(client, name="Périodes", code="DATE-TEST")
    _create_assessment(client, module_id=module_id, score=19, assessment_date="2026-11-30")
    _create_assessment(client, module_id=module_id, score=8, assessment_date="2026-12-01")
    _create_assessment(client, module_id=module_id, score=10, assessment_date="2026-12-07")

    for path in ("/recommendations/", f"/recommendations/{module_id}"):
        response = client.get(path, params={"start_date": "2026-12-01", "end_date": "2026-12-07"})
        assert response.status_code == 200
        item, = response.json()["recommendations"]
        assert item["average"] == 9
        assert item["trend"] == 2
        assert item["reason_codes"] == ["BELOW_TWELVE"]
        assert client.get(path, params={
            "start_date": "2026-12-07", "end_date": "2026-12-01"
        }).status_code == 422
