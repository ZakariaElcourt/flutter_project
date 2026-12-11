"""Tests de validation et de sérialisation des schémas Pydantic."""

from datetime import date, datetime

import pytest
from pydantic import ValidationError

from app.models import Assessment, Module
from app.schemas import (
    AssessmentCreate,
    AssessmentResponse,
    AssessmentUpdate,
    ModuleCreate,
    ModuleResponse,
    ModuleUpdate,
)


def test_valid_module_is_accepted() -> None:
    module = ModuleCreate(
        name="Algorithmes",
        code="ALGO-101",
        coefficient=2.5,
    )

    assert module.name == "Algorithmes"
    assert module.coefficient == 2.5


@pytest.mark.parametrize("coefficient", [0, -1])
def test_module_coefficient_must_be_positive(coefficient: float) -> None:
    with pytest.raises(ValidationError):
        ModuleCreate(
            name="Algorithmes",
            code="ALGO-101",
            coefficient=coefficient,
        )


def test_module_name_and_code_cannot_be_blank() -> None:
    with pytest.raises(ValidationError):
        ModuleCreate(name="  ", code="ALGO-101", coefficient=1)

    with pytest.raises(ValidationError):
        ModuleCreate(name="Algorithmes", code="  ", coefficient=1)


def test_assessment_with_score_fifteen_is_accepted() -> None:
    assessment = AssessmentCreate(
        module_id=1,
        title="Examen final",
        score=15,
        assessment_date=date(2026, 12, 1),
    )

    assert assessment.score == 15
    assert assessment.study_duration == 0


@pytest.mark.parametrize("score", [-0.1, 20.1])
def test_assessment_score_outside_range_is_rejected(score: float) -> None:
    with pytest.raises(ValidationError):
        AssessmentCreate(
            module_id=1,
            title="Examen final",
            score=score,
            assessment_date=date(2026, 12, 1),
        )


@pytest.mark.parametrize("score", [0, 20])
def test_assessment_score_range_boundaries_are_accepted(score: float) -> None:
    assessment = AssessmentCreate(
        module_id=1,
        title="Examen final",
        score=score,
        assessment_date=date(2026, 12, 1),
    )

    assert assessment.score == score


def test_negative_study_duration_is_rejected() -> None:
    with pytest.raises(ValidationError):
        AssessmentCreate(
            module_id=1,
            title="Examen final",
            score=15,
            assessment_date=date(2026, 12, 1),
            study_duration=-1,
        )


def test_updates_accept_partial_fields() -> None:
    module_update = ModuleUpdate(name="Nouveau nom")
    assessment_update = AssessmentUpdate(score=18)

    assert module_update.model_dump(exclude_unset=True) == {"name": "Nouveau nom"}
    assert assessment_update.model_dump(exclude_unset=True) == {"score": 18.0}


def test_response_schemas_read_sqlalchemy_objects() -> None:
    module = Module(
        id=1,
        name="Algorithmes",
        code="ALGO-101",
        coefficient=2.5,
        created_at=datetime(2026, 12, 1),
    )
    assessment = Assessment(
        id=2,
        module_id=1,
        title="Examen final",
        score=15,
        assessment_date=date(2026, 12, 1),
        study_duration=30,
        created_at=datetime(2026, 12, 2),
    )

    module_response = ModuleResponse.model_validate(module)
    assessment_response = AssessmentResponse.model_validate(assessment)

    assert module_response.id == 1
    assert assessment_response.id == 2
    assert assessment_response.module_id == 1

