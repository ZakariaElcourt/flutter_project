"""Modèle ORM d'une séance de révision."""

from datetime import date, datetime
from typing import TYPE_CHECKING

from sqlalchemy import (
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    ForeignKeyConstraint,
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
    from app.models.module import Module
    from app.models.user import User


class StudySession(Base):
    """Séance de travail rattachée à un module existant."""

    __tablename__ = "study_sessions"
    __table_args__ = (
        CheckConstraint(
            "duration_minutes > 0",
            name="ck_study_sessions_duration_positive",
        ),
        Index(
            "ix_study_sessions_module_date",
            "module_id",
            "session_date",
        ),
        ForeignKeyConstraint(
            ["module_id", "user_id"],
            ["modules.id", "modules.user_id"],
            name="fk_study_sessions_module_owner",
            ondelete="CASCADE",
        ),
        UniqueConstraint(
            "assessment_id",
            name="uq_study_sessions_assessment_id",
        ),
        Index("ix_study_sessions_user_id", "user_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    module_id: Mapped[int] = mapped_column(
        ForeignKey("modules.id", ondelete="CASCADE"),
        nullable=False,
    )
    user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=True,
    )
    title: Mapped[str] = mapped_column(String, nullable=False)
    assessment_id: Mapped[int | None] = mapped_column(
        ForeignKey("assessments.id", ondelete="CASCADE"),
        nullable=True,
    )
    session_date: Mapped[date] = mapped_column(Date, nullable=False)
    duration_minutes: Mapped[int] = mapped_column(Integer, nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        default=utc_now_naive,
    )

    module: Mapped["Module"] = relationship(
        "Module",
        back_populates="study_sessions",
        foreign_keys=[module_id],
    )
    user: Mapped["User | None"] = relationship(
        "User",
        back_populates="study_sessions",
        foreign_keys=[user_id],
    )
