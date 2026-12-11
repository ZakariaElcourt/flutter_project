"""Schémas d'inscription, de connexion et de réponse d'authentification."""

from datetime import datetime
from typing import Annotated

from pydantic import (
    BaseModel,
    ConfigDict,
    EmailStr,
    StringConstraints,
    field_validator,
)

RegistrationPassword = Annotated[
    str,
    StringConstraints(min_length=12, max_length=128),
]
LoginPassword = Annotated[
    str,
    StringConstraints(min_length=1, max_length=128),
]


class EmailRequest(BaseModel):
    email: EmailStr

    @field_validator("email", mode="before")
    @classmethod
    def normalize_email(cls, value: object) -> object:
        if isinstance(value, str):
            return value.strip().casefold()
        return value


RegistrationFullName = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=255),
]


class RegistrationRequest(EmailRequest):
    full_name: RegistrationFullName
    password: RegistrationPassword


class LoginRequest(EmailRequest):
    password: LoginPassword


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    email: EmailStr
    is_active: bool
    created_at: datetime
    updated_at: datetime


class AccessTokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserResponse
