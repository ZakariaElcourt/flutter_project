"""Modèle ORM d'une évaluation."""

from datetime import date, datetime
from typing import TYPE_CHECKING

from sqlalchemy import (
    CheckConstraint,
    Date,
    DateTime,
    Float,
    ForeignKey,
    ForeignKeyConstraint,
    Index,
    Integer,
    String,
    Text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.time import utc_now_naive
from app.database.base import Base

if TYPE_CHECKING:
    from app.models.module import Module
    from app.models.user import User


class Assessment(Base):
    """Note obtenue lors d'une évaluation d'un module."""

    __tablename__ = "assessments"
    __table_args__ = (
        CheckConstraint(
            "score >= 0 AND score <= 20",
            name="ck_assessments_score_range",
        ),
        CheckConstraint(
            "study_duration >= 0",
            name="ck_assessments_study_duration_nonnegative",
        ),
        ForeignKeyConstraint(
            ["module_id", "user_id"],
            ["modules.id", "modules.user_id"],
            name="fk_assessments_module_owner",
            ondelete="CASCADE",
        ),
        Index("ix_assessments_user_id", "user_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    module_id: Mapped[int] = mapped_column(
        ForeignKey("modules.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=True,
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    score: Mapped[float] = mapped_column(Float, nullable=False)
    assessment_date: Mapped[date] = mapped_column(Date, nullable=False)
    study_duration: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=0,
    )
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        default=utc_now_naive,
    )

    module: Mapped["Module"] = relationship(
        "Module",
        back_populates="assessments",
        foreign_keys=[module_id],
    )
    user: Mapped["User | None"] = relationship(
        "User",
        back_populates="assessments",
        foreign_keys=[user_id],
    )
