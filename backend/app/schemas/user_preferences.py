"""Schémas Pydantic pour les préférences utilisateur."""

from datetime import datetime
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

Theme = Literal["system", "light", "dark"]
Language = Literal["fr", "en", "ar"]
PositiveProfileId = Annotated[int, Field(gt=0)]


class UserPreferencesCreate(BaseModel):
    """Payload de création des préférences d'un profil existant."""

    profile_id: PositiveProfileId
    theme: Theme = "system"
    notifications_enabled: bool = True
    language: Language = "fr"


class UserPreferencesUpdate(BaseModel):
    """Préférences modifiables, transmises partiellement."""

    theme: Theme | None = None
    notifications_enabled: bool | None = None
    language: Language | None = None

    @model_validator(mode="after")
    def reject_null_values(self) -> "UserPreferencesUpdate":
        """Les champs peuvent être omis, mais pas définis à null."""
        for field in ("theme", "notifications_enabled", "language"):
            if field in self.model_fields_set and getattr(self, field) is None:
                raise ValueError(f"{field} ne peut pas être nul.")
        return self


class UserPreferencesResponse(BaseModel):
    """Préférences renvoyées depuis l'objet ORM."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    profile_id: int
    theme: Theme
    notifications_enabled: bool
    language: Language
    updated_at: datetime
