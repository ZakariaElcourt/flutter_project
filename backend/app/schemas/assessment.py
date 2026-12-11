"""Schémas Pydantic pour la validation des évaluations."""

from datetime import date, datetime
from typing import Annotated

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
    model_validator,
)

AssessmentTitle = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=200),
]
AssessmentScore = Annotated[float, Field(ge=0, le=20)]
StudyDuration = Annotated[int, Field(ge=0)]


class AssessmentBase(BaseModel):
    """Champs communs et obligatoires d'une évaluation."""

    title: AssessmentTitle
    score: AssessmentScore
    assessment_date: date
    study_duration: StudyDuration = Field(
        default=0,
        description=(
            "Durée d'étude en minutes. Une séance de révision liée est créée "
            "automatiquement lorsque la valeur est supérieure à zéro."
        ),
    )
    notes: str | None = None


class AssessmentCreate(AssessmentBase):
    """Payload de création d'une évaluation."""

    module_id: int = Field(gt=0)


class AssessmentUpdate(BaseModel):
    """Payload partiel de modification d'une évaluation."""

    title: AssessmentTitle | None = None
    score: AssessmentScore | None = None
    assessment_date: date | None = None
    study_duration: StudyDuration | None = None
    notes: str | None = None

    @model_validator(mode="after")
    def reject_null_required_fields(self) -> "AssessmentUpdate":
        """Les champs absents sont facultatifs, les champs requis restent non nuls."""
        for field in ("title", "score", "assessment_date", "study_duration"):
            if field in self.model_fields_set and getattr(self, field) is None:
                raise ValueError(f"{field} ne peut pas être nul.")
        return self


class AssessmentResponse(AssessmentBase):
    """Évaluation renvoyée par l'API, lisible depuis un objet ORM."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    module_id: int
    created_at: datetime
