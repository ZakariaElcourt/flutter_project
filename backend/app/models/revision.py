"""Academic periods, deadlines and private practice history."""
from datetime import date

from sqlalchemy import JSON, ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.database.base import Base


class Owned:
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)


class Semester(Owned, Base):
    __tablename__ = "semesters"
    title: Mapped[str] = mapped_column(String(100))
    start: Mapped[date]
    end: Mapped[date]


class Exam(Owned, Base):
    __tablename__ = "exams"
    semester_id: Mapped[int] = mapped_column(ForeignKey("semesters.id", ondelete="CASCADE"))
    module_id: Mapped[int] = mapped_column(ForeignKey("modules.id", ondelete="CASCADE"))
    title: Mapped[str] = mapped_column(String(100))
    day: Mapped[date]


class Deck(Owned, Base):
    __tablename__ = "practice_decks"
    module_id: Mapped[int] = mapped_column(ForeignKey("modules.id", ondelete="CASCADE"))
    title: Mapped[str] = mapped_column(String(255))
    cards: Mapped[list] = mapped_column(JSON)


class Attempt(Owned, Base):
    __tablename__ = "practice_attempts"
    deck_id: Mapped[int] = mapped_column(ForeignKey("practice_decks.id", ondelete="CASCADE"))
    day: Mapped[date]
    mode: Mapped[str] = mapped_column(String(12))
    correct: Mapped[int]
    total: Mapped[int]


class FocusReceipt(Base):
    """A retry after losing the response must not add another session."""
    __tablename__ = "focus_receipts"
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    end_ms: Mapped[int] = mapped_column(primary_key=True)
