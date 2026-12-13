"""Schémas Pydantic pour le profil étudiant."""

from datetime import datetime
from typing import Annotated

from pydantic import (
    BaseModel,
    ConfigDict,
    EmailStr,
    StringConstraints,
    model_validator,
)

ProfileName = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=255),
]
OptionalProfileText = Annotated[
    str,
    StringConstraints(strip_whitespace=True, max_length=255),
]


class StudentProfileCreate(BaseModel):
    """Payload requis à la création d'un profil."""

    full_name: ProfileName
    email: EmailStr
    student_code: OptionalProfileText | None = None
    filiere: OptionalProfileText | None = None
    academic_year: OptionalProfileText | None = None
    avatar_url: OptionalProfileText | None = None


class StudentProfileUpdate(BaseModel):
    """Champs modifiables du profil, transmis partiellement."""

    full_name: ProfileName | None = None
    email: EmailStr | None = None
    student_code: OptionalProfileText | None = None
    filiere: OptionalProfileText | None = None
    academic_year: OptionalProfileText | None = None
    avatar_url: OptionalProfileText | None = None

    @model_validator(mode="after")
    def reject_null_required_fields(self) -> "StudentProfileUpdate":
        """Les champs obligatoires peuvent être omis, mais pas effacés."""
        for field in ("full_name", "email"):
            if field in self.model_fields_set and getattr(self, field) is None:
                raise ValueError(f"{field} ne peut pas être nul.")
        return self


class StudentProfileResponse(BaseModel):
    """Profil renvoyé par l'API depuis l'objet ORM."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    full_name: str
    email: EmailStr
    student_code: str | None
    filiere: str | None
    academic_year: str | None
    avatar_url: str | None
    created_at: datetime
    updated_at: datetime
