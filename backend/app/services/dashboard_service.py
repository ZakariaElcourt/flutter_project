"""Assemblage des indicateurs destinés à l'écran Dashboard."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import Module, StudySession

from app.schemas.dashboard import (
    DashboardModuleStatistics,
    DashboardRecentAssessment,
    DashboardRecentSession,
    DashboardResponse,
)
from app.services.calculation_service import get_general_statistics


def get_dashboard_data(db: Session, user_id: int) -> DashboardResponse:
    """Construit le Dashboard à partir des données calculées depuis SQLite."""
    statistics = get_general_statistics(db, user_id=user_id)
    recent_assessments = sorted(
        statistics.evolution,
        key=lambda item: (item.assessment_date, item.id),
        reverse=True,
    )[:5]

    recent_sessions = db.execute(
        select(StudySession, Module.name)
        .join(Module, StudySession.module_id == Module.id)
        .where(StudySession.user_id == user_id, Module.user_id == user_id)
        .order_by(StudySession.session_date.desc(), StudySession.id.desc())
        .limit(5)
    )

    return DashboardResponse(
        total_modules=statistics.total_modules,
        total_assessments=statistics.total_assessments,
        total_study_sessions=statistics.total_study_sessions,
        overall_average=statistics.overall_average,
        total_study_minutes=statistics.total_study_duration,
        total_study_hours=round(statistics.total_study_duration / 60, 2),
        total_study_time=(
            f"{statistics.study_hours} h {statistics.study_minutes:02d} min"
        ),
        modules=[
            DashboardModuleStatistics(
                id=module.id,
                name=module.name,
                code=module.code,
                coefficient=module.coefficient,
                assessment_count=module.assessment_count,
                study_session_count=module.study_session_count,
                average=module.average,
                trend=module.evolution,
                study_duration=module.total_study_duration,
                best_score=module.best_score,
                lowest_score=module.lowest_score,
            )
            for module in statistics.modules
        ],
        recent_assessments=[
            DashboardRecentAssessment(
                id=assessment.id,
                title=assessment.title,
                module_id=assessment.module_id,
                module_name=assessment.module_name,
                score=assessment.score,
                assessment_date=assessment.assessment_date,
                study_duration=assessment.study_duration,
            )
            for assessment in recent_assessments
        ],
        recent_study_sessions=[
            DashboardRecentSession(
                id=session.id,
                title=session.title,
                module_name=module_name,
                session_date=session.session_date,
                duration_minutes=session.duration_minutes,
            )
            for session, module_name in recent_sessions
        ],
        grade_evolution=statistics.evolution,
    )
