"""Helpers d'authentification pour les tests d'intégration API."""

from sqlalchemy.orm import sessionmaker

from app.core.security import create_access_token
from app.models import User


def authenticated_headers(
    session_factory: sessionmaker,
    *,
    email: str = "owner@example.test",
) -> dict[str, str]:
    with session_factory() as db:
        user = User(
            email=email,
            hashed_password="unused-test-password-hash",
            is_active=True,
        )
        db.add(user)
        db.commit()
        db.refresh(user)
        token = create_access_token(user.id)
    return {"Authorization": f"Bearer {token}"}
