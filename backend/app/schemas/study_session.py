"""Schémas Pydantic pour les séances de révision."""

from datetime import date, datetime
from typing import Annotated

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
    model_validator,
)

StudySessionTitle = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1),
]
PositiveDuration = Annotated[int, Field(gt=0)]
PositiveModuleId = Annotated[int, Field(gt=0)]


class StudySessionCreate(BaseModel):
    """Payload requis à la création d'une séance."""

    module_id: PositiveModuleId
    title: StudySessionTitle
    session_date: date
    duration_minutes: PositiveDuration
    description: str | None = None


class StudySessionUpdate(BaseModel):
    """Champs modifiables d'une séance, transmis partiellement."""

    module_id: PositiveModuleId | None = None
    title: StudySessionTitle | None = None
    session_date: date | None = None
    duration_minutes: PositiveDuration | None = None
    description: str | None = None

    @model_validator(mode="after")
    def reject_null_required_fields(self) -> "StudySessionUpdate":
        """Les champs requis peuvent être omis, mais ne peuvent pas être annulés."""
        for field in (
            "module_id",
            "title",
            "session_date",
            "duration_minutes",
        ):
            if field in self.model_fields_set and getattr(self, field) is None:
                raise ValueError(f"{field} ne peut pas être nul.")
        return self


class StudySessionResponse(BaseModel):
    """Séance renvoyée par l'API depuis l'objet ORM."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    module_id: int
    title: str
    session_date: date
    duration_minutes: int
    description: str | None
    created_at: datetime
    assessment_id: int | None
