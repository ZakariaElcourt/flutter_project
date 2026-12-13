"""Modèle ORM du profil étudiant."""

from datetime import datetime
from typing import TYPE_CHECKING

from sqlalchemy import DateTime, ForeignKey, Integer, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.time import utc_now_naive
from app.database.base import Base

if TYPE_CHECKING:
    from app.models.user_preferences import UserPreferences
    from app.models.user import User


class StudentProfile(Base):
    """Profil associé aux préférences utilisateur."""

    __tablename__ = "student_profile"
    __table_args__ = (
        UniqueConstraint("user_id", name="uq_student_profile_user_id"),
        UniqueConstraint("id", "user_id", name="uq_student_profile_id_user_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    full_name: Mapped[str] = mapped_column(String, nullable=False)
    email: Mapped[str] = mapped_column(String, nullable=False)
    student_code: Mapped[str | None] = mapped_column(String, nullable=True)
    filiere: Mapped[str | None] = mapped_column(String, nullable=True)
    academic_year: Mapped[str | None] = mapped_column(String, nullable=True)
    avatar_url: Mapped[str | None] = mapped_column(String, nullable=True)
    user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=True,
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        default=utc_now_naive,
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        default=utc_now_naive,
        onupdate=utc_now_naive,
    )

    preferences: Mapped["UserPreferences | None"] = relationship(
        "UserPreferences",
        back_populates="profile",
        cascade="all, delete-orphan",
        passive_deletes=True,
        uselist=False,
        foreign_keys="UserPreferences.profile_id",
    )
    user: Mapped["User | None"] = relationship(
        "User",
        back_populates="profile",
        foreign_keys=[user_id],
    )
