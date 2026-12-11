"""Modèle ORM des préférences utilisateur."""

from datetime import datetime
from typing import TYPE_CHECKING

from sqlalchemy import (
    Boolean,
    DateTime,
    ForeignKey,
    Integer,
    String,
    UniqueConstraint,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.time import utc_now_naive
from app.database.base import Base

if TYPE_CHECKING:
    from app.models.student_profile import StudentProfile
    from app.models.user import User


class UserPreferences(Base):
    """Configuration unique associée à un profil étudiant."""

    __tablename__ = "user_preferences"
    __table_args__ = (
        UniqueConstraint("profile_id", name="uq_user_preferences_profile_id"),
        UniqueConstraint("user_id", name="uq_user_preferences_user_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    profile_id: Mapped[int] = mapped_column(
        ForeignKey("student_profile.id", ondelete="CASCADE"),
        nullable=False,
    )
    user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=True,
    )
    theme: Mapped[str] = mapped_column(
        String,
        nullable=False,
        default="system",
        server_default=text("'system'"),
    )
    notifications_enabled: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True,
        server_default=text("1"),
    )
    language: Mapped[str] = mapped_column(
        String,
        nullable=False,
        default="fr",
        server_default=text("'fr'"),
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        default=utc_now_naive,
        onupdate=utc_now_naive,
    )

    profile: Mapped["StudentProfile"] = relationship(
        "StudentProfile",
        back_populates="preferences",
        foreign_keys=[profile_id],
    )
    user: Mapped["User | None"] = relationship(
        "User",
        back_populates="preferences",
        foreign_keys=[user_id],
    )
