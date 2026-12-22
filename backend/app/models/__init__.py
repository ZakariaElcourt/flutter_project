"""Modèles ORM de l'application."""

from app.models.assessment import Assessment
from app.models.module import Module
from app.models.revision import Attempt, Deck, Exam, Semester
from app.models.student_profile import StudentProfile
from app.models.study_session import StudySession
from app.models.user import User
from app.models.user_preferences import UserPreferences

__all__ = [
    "Attempt", "Deck", "Exam", "Semester",
    "Assessment",
    "Module",
    "StudentProfile",
    "StudySession",
    "User",
    "UserPreferences",
]

from .revocation import RevokedToken
