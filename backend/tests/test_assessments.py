"""Tests des routes assessments sur une base SQLite temporaire."""

import sqlite3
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
    """Fournit une base isolée sans démarrer le lifespan de la base réelle."""
    test_database = tmp_path / "assessments_test.db"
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


def _create_module(client: TestClient, code: str) -> int:
    response = client.post(
        "/modules/",
        json={
            "name": f"Module {code}",
            "code": code,
            "coefficient": 2,
        },
    )
    assert response.status_code == 201
    return response.json()["id"]


def _assessment_payload(
    module_id: int,
    *,
    title: str = "Examen",
    score: float = 15,
    assessment_date: str = "2026-05-10",
    study_duration: int = 60,
) -> dict[str, int | float | str]:
    return {
        "module_id": module_id,
        "title": title,
        "score": score,
        "assessment_date": assessment_date,
        "study_duration": study_duration,
    }


def test_linked_duration_lifecycle(client: TestClient, tmp_path: Path) -> None:
    module_id = _create_module(client, "TIME")
    created = client.post("/assessments/", json=_assessment_payload(module_id, study_duration=25))
    assert created.status_code == 201
    assessment_id = created.json()["id"]
    url = f"/assessments/{assessment_id}"

    def check(minutes: int) -> None:
        dashboard = client.get("/dashboard/").json()
        assert dashboard["total_study_minutes"] == minutes
        assert dashboard["total_study_sessions"] == int(minutes > 0)
        if minutes:
            assert client.get(url).json()["study_duration"] == minutes
        else:
            assert client.get(url).status_code == 404
        with sqlite3.connect(tmp_path / "assessments_test.db") as db:
            rows = db.execute("SELECT assessment_id, duration_minutes FROM study_sessions").fetchall()
            assert rows == ([(assessment_id, minutes)] if minutes else [])
            grades = db.execute("SELECT id, study_duration FROM assessments").fetchall()
            assert grades == rows

    check(25)
    assert client.put(url, json={"study_duration": 40}).status_code == 200
    check(40)
    assert client.put(url, json={"score": 17}).status_code == 200
    check(40)
    assert client.delete(url).status_code == 204
    check(0)


def test_eniad_learning_path(client: TestClient) -> None:
    def module(name: str) -> int:
        result = client.post("/modules/", json={"name": name, "code": name, "coefficient": 2.5})
        assert result.status_code == 201
        return result.json()["id"]

    def grade(mid: int, score: int, day: int) -> int:
        data = _assessment_payload(mid, score=score, assessment_date=f"2026-05-{day:02d}")
        result = client.post("/assessments/", json=data)
        assert result.status_code == 201
        return result.json()["id"]

    def advice(**params):
        result = client.get("/recommendations/", params=params)
        assert result.status_code == 200
        return result.json()["recommendations"]

    dart = module("Dart")
    empty = client.get("/dashboard/").json()
    assert empty["overall_average"] is None
    assert empty["modules"][0]["trend"] is None
    assert "NO_GRADES" in advice()[0]["reason_codes"]
    grade(dart, 14, 1)
    assert client.get("/dashboard/").json()["modules"][0]["trend"] is None
    assert "ONE_GRADE" in advice()[0]["reason_codes"]
    grade(dart, 11, 2)
    last = grade(dart, 8, 3)
    flutter = module("Flutter")
    grade(flutter, 13, 1)
    grade(flutter, 16, 2)

    def verify(average, trend, overall, priority):
        data = client.get("/dashboard/").json()
        assert data["overall_average"] == overall
        assert data["total_study_minutes"] == 300
        assert data["total_study_sessions"] == 5
        assert {m["id"]: (m["average"], m["trend"]) for m in data["modules"]} == {
            dart: (average, trend), flutter: (14.5, 3)
        }
        expected = {"Flutter": "LOW"}
        if priority:
            expected["Dart"] = priority
        assert {r["module_name"]: r["priority"] for r in advice()} == expected

    verify(11, -3, 12.75, "HIGH")
    url = f"/assessments/{last}"
    assert client.put(url, json={"score": 11}).status_code == 200
    verify(12, 0, 13.25, None)
    assert advice(module_id=dart) == []
    assert client.put(url, json={"score": 17}).status_code == 200
    verify(14, 6, 14.25, "LOW")
    filtered = advice(module_id=dart, start_date="2026-05-01", end_date="2026-05-02")
    assert [(r["module_name"], r["average"], r["trend"], r["priority"]) for r in filtered] == [
        ("Dart", 12.5, -3, "HIGH")
    ]
    for score in (-1, 21):
        assert client.put(url, json={"score": score}).status_code == 422
    verify(14, 6, 14.25, "LOW")
    for score in (0, 20):
        result = client.put(url, json={"score": score})
        assert result.status_code == 200
        assert result.json()["score"] == score


def test_assessment_crud_and_module_filter(client: TestClient) -> None:
    first_module_id = _create_module(client, "ASSESS-101")
    second_module_id = _create_module(client, "ASSESS-202")

    older_assessment = client.post(
        "/assessments/",
        json=_assessment_payload(
            first_module_id,
            title="Contrôle continu",
            score=12,
            assessment_date="2026-01-10",
        ),
    )
    newer_assessment = client.post(
        "/assessments/",
        json=_assessment_payload(
            first_module_id,
            title="Examen final",
            score=15,
            assessment_date="2026-05-10",
        ),
    )
    other_module_assessment = client.post(
        "/assessments/",
        json=_assessment_payload(
            second_module_id,
            title="Projet",
            score=18,
            assessment_date="2026-06-10",
        ),
    )

    assert older_assessment.status_code == 201
    assert newer_assessment.status_code == 201
    assert other_module_assessment.status_code == 201
    assert newer_assessment.json()["module_id"] == first_module_id

    listing = client.get("/assessments/")
    assert listing.status_code == 200
    assert [item["title"] for item in listing.json()] == [
        "Projet",
        "Examen final",
        "Contrôle continu",
    ]

    filtered = client.get(
        "/assessments/",
        params={"module_id": first_module_id},
    )
    assert filtered.status_code == 200
    assert [item["title"] for item in filtered.json()] == [
        "Examen final",
        "Contrôle continu",
    ]

    assessment_id = newer_assessment.json()["id"]
    fetched = client.get(f"/assessments/{assessment_id}")
    assert fetched.status_code == 200
    assert fetched.json()["id"] == assessment_id

    updated = client.put(
        f"/assessments/{assessment_id}",
        json={"score": 17, "title": "Examen final corrigé"},
    )
    assert updated.status_code == 200
    assert updated.json()["score"] == 17
    assert updated.json()["title"] == "Examen final corrigé"
    assert updated.json()["module_id"] == first_module_id

    deleted = client.delete(f"/assessments/{assessment_id}")
    assert deleted.status_code == 204
    assert deleted.content == b""
    assert client.get(f"/assessments/{assessment_id}").status_code == 404


def test_creating_assessment_for_missing_module_returns_404(
    client: TestClient,
) -> None:
    response = client.post(
        "/assessments/",
        json=_assessment_payload(999),
    )

    assert response.status_code == 404


def test_assessment_score_over_twenty_returns_422(client: TestClient) -> None:
    module_id = _create_module(client, "ASSESS-SCORE")
    response = client.post(
        "/assessments/",
        json=_assessment_payload(module_id, score=20.1),
    )

    assert response.status_code == 422


def test_negative_study_duration_returns_422(client: TestClient) -> None:
    module_id = _create_module(client, "ASSESS-DURATION")
    response = client.post(
        "/assessments/",
        json=_assessment_payload(module_id, study_duration=-1),
    )

    assert response.status_code == 422


def test_null_required_assessment_update_field_returns_422(
    client: TestClient,
) -> None:
    response = client.put(
        "/assessments/1",
        json={"score": None},
    )

    assert response.status_code == 422


def test_missing_assessment_returns_404_for_read_update_and_delete(
    client: TestClient,
) -> None:
    assert client.get("/assessments/999").status_code == 404
    assert client.put("/assessments/999", json={"score": 10}).status_code == 404
    assert client.delete("/assessments/999").status_code == 404


def test_assessment_routes_are_listed_in_openapi(client: TestClient) -> None:
    response = client.get("/openapi.json")
    assert response.status_code == 200

    schema = response.json()
    assert "/assessments/" in schema["paths"]
    assert "/assessments/{assessment_id}" in schema["paths"]
    assert schema["paths"]["/assessments/"]["get"]["tags"] == ["Assessments"]
    assert schema["paths"]["/assessments/"]["post"]["tags"] == ["Assessments"]


def test_assessment_duration_creates_and_syncs_study_session(
    client: TestClient,
) -> None:
    module_id = _create_module(client, "ASSESS-SESSION")
    created = client.post(
        "/assessments/",
        json=_assessment_payload(
            module_id,
            title="Examen",
            assessment_date="2026-05-10",
            study_duration=90,
        ),
    )
    assert created.status_code == 201
    assessment_id = created.json()["id"]

    sessions = client.get("/study-sessions/").json()
    assert len(sessions) == 1
    session = sessions[0]
    assert session["title"] == "Révision — Examen"
    assert session["session_date"] == "2026-05-10"
    assert session["duration_minutes"] == 90
    session_id = session["id"]

    updated = client.put(
        f"/assessments/{assessment_id}",
        json={
            "title": "Examen corrigé",
            "assessment_date": "2026-05-12",
            "study_duration": 45,
        },
    )
    assert updated.status_code == 200
    sessions = client.get("/study-sessions/").json()
    assert sessions[0]["id"] == session_id
    assert sessions[0]["title"] == "Révision — Examen corrigé"
    assert sessions[0]["session_date"] == "2026-05-12"
    assert sessions[0]["duration_minutes"] == 45

    session_deleted = client.delete(f"/study-sessions/{session_id}")
    assert session_deleted.status_code == 204
    assessment = client.get(f"/assessments/{assessment_id}").json()
    assert assessment["study_duration"] == 0
    assert client.get("/study-sessions/").json() == []

    zeroed = client.put(
        f"/assessments/{assessment_id}",
        json={"study_duration": 30},
    )
    assert zeroed.status_code == 200
    assert len(client.get("/study-sessions/").json()) == 1
    assert client.put(
        f"/assessments/{assessment_id}",
        json={"study_duration": 0},
    ).status_code == 200
    assert client.get("/study-sessions/").json() == []

    client.put(
        f"/assessments/{assessment_id}",
        json={"study_duration": 20},
    )
    assert client.delete(f"/assessments/{assessment_id}").status_code == 204
    assert client.get("/study-sessions/").json() == []



def test_average_after_correction_and_deletion(client):
    module = _create_module(client, "AVG")
    def check(expected):
        data = client.get("/dashboard/").json()
        assert data["overall_average"] == data["modules"][0]["average"] == expected
    paths = []
    for score in (10, 18):
        result = client.post("/assessments/", json=_assessment_payload(module, score=score))
        paths.append("/assessments/" + str(result.json()["id"]))
    check(14)
    client.put(paths[1], json={"score": 16}).raise_for_status()
    check(13)
    client.delete(paths[0]).raise_for_status()
    check(16)
    client.delete(paths[1]).raise_for_status()
    check(None)
