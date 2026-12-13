"""Schémas Pydantic pour la validation des modules."""

from datetime import datetime
from typing import Annotated

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
    model_validator,
)

ModuleName = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=150),
]
ModuleCode = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=50),
]
PositiveCoefficient = Annotated[float, Field(gt=0)]


class ModuleBase(BaseModel):
    """Champs communs et obligatoires d'un module."""

    name: ModuleName
    code: ModuleCode
    coefficient: PositiveCoefficient
    description: str | None = None


class ModuleCreate(ModuleBase):
    """Payload de création d'un module."""


class ModuleUpdate(BaseModel):
    """Payload partiel de modification d'un module."""

    name: ModuleName | None = None
    code: ModuleCode | None = None
    coefficient: PositiveCoefficient | None = None
    description: str | None = None

    @model_validator(mode="after")
    def reject_null_required_fields(self) -> "ModuleUpdate":
        """Les champs absents sont facultatifs, mais les champs requis restent non nuls."""
        for field in ("name", "code", "coefficient"):
            if field in self.model_fields_set and getattr(self, field) is None:
                raise ValueError(f"{field} ne peut pas être nul.")
        return self


class ModuleResponse(ModuleBase):
    """Module renvoyé par l'API, lisible depuis un objet ORM."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    created_at: datetime
