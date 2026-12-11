"""Modèle ORM d'un module pédagogique."""

from datetime import datetime
from typing import TYPE_CHECKING

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.time import utc_now_naive
from app.database.base import Base

if TYPE_CHECKING:
    from app.models.assessment import Assessment
    from app.models.study_session import StudySession
    from app.models.user import User


class Module(Base):
    """Module pédagogique auquel peuvent être rattachées des évaluations."""

    __tablename__ = "modules"
    __table_args__ = (
        CheckConstraint("coefficient > 0", name="ck_modules_coefficient_positive"),
        UniqueConstraint("user_id", "code", name="uq_modules_user_id_code"),
        UniqueConstraint("id", "user_id", name="uq_modules_id_user_id"),
        Index("ix_modules_user_id", "user_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    name: Mapped[str] = mapped_column(String(150), nullable=False)
    code: Mapped[str] = mapped_column(String(50), nullable=False)
    coefficient: Mapped[float] = mapped_column(Float, nullable=False)
    user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=True,
    )
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        default=utc_now_naive,
    )

    assessments: Mapped[list["Assessment"]] = relationship(
        "Assessment",
        back_populates="module",
        cascade="all, delete-orphan",
        passive_deletes=True,
        foreign_keys="Assessment.module_id",
    )
    study_sessions: Mapped[list["StudySession"]] = relationship(
        "StudySession",
        back_populates="module",
        cascade="all, delete-orphan",
        passive_deletes=True,
        foreign_keys="StudySession.module_id",
    )
    user: Mapped["User | None"] = relationship(
        "User",
        back_populates="modules",
        foreign_keys=[user_id],
    )
