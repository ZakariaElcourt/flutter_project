"""Calcul centralisé des moyennes et indicateurs pédagogiques."""

from collections.abc import Iterable, Iterator, Sequence
from contextlib import contextmanager
from datetime import date

from sqlalchemy import func, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, selectinload
from sqlalchemy.sql.elements import ColumnElement

from app.models import Assessment, Module, StudySession
from app.schemas.statistics import (
    AssessmentEvolutionPoint,
    GeneralStatistics,
    ModuleStatistics,
)


class CalculationDatabaseError(Exception):
    """La lecture des données nécessaires aux calculs a échoué."""


@contextmanager
def _database_operation(db: Session) -> Iterator[None]:
    """Annule une éventuelle transaction et signale les erreurs SQLAlchemy."""
    try:
        yield
    except SQLAlchemyError as exc:
        db.rollback()
        raise CalculationDatabaseError(
            "Impossible de charger les données pour les statistiques."
        ) from exc


def _assessment_conditions(
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[ColumnElement[bool]]:
    conditions: list[ColumnElement[bool]] = [
        Assessment.user_id == user_id,
    ]
    if module_id is not None:
        conditions.append(Assessment.module_id == module_id)
    if start_date is not None:
        conditions.append(Assessment.assessment_date >= start_date)
    if end_date is not None:
        conditions.append(Assessment.assessment_date <= end_date)
    return conditions


def _study_session_conditions(
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[ColumnElement[bool]]:
    conditions: list[ColumnElement[bool]] = [
        StudySession.user_id == user_id,
    ]
    if module_id is not None:
        conditions.append(StudySession.module_id == module_id)
    if start_date is not None:
        conditions.append(StudySession.session_date >= start_date)
    if end_date is not None:
        conditions.append(StudySession.session_date <= end_date)
    return conditions


def _load_modules_with_assessments(
    db: Session,
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[Module]:
    assessment_conditions = _assessment_conditions(
        user_id=user_id,
        start_date=start_date,
        end_date=end_date,
    )
    assessment_relationship = (
        selectinload(Module.assessments.and_(*assessment_conditions))
        if assessment_conditions
        else selectinload(Module.assessments)
    )
    session_conditions = _study_session_conditions(
        user_id=user_id,
        start_date=start_date,
        end_date=end_date,
    )
    study_session_relationship = (
        selectinload(Module.study_sessions.and_(*session_conditions))
        if session_conditions
        else selectinload(Module.study_sessions)
    )
    statement = (
        select(Module)
        .options(assessment_relationship, study_session_relationship)
        .order_by(Module.id)
        .execution_options(populate_existing=True)
    )
    statement = statement.where(Module.user_id == user_id)
    if module_id is not None:
        statement = statement.where(Module.id == module_id)
    with _database_operation(db):
        return list(db.scalars(statement).all())


def _mean(scores: Sequence[float]) -> float | None:
    return sum(scores) / len(scores) if scores else None


def _weighted_average(
    module_averages: Iterable[tuple[float, float | None]],
) -> float | None:
    weighted_sum = 0.0
    total_coefficient = 0.0
    for coefficient, average in module_averages:
        if average is None:
            continue
        weighted_sum += average * coefficient
        total_coefficient += coefficient

    if total_coefficient == 0:
        return None
    return round(weighted_sum / total_coefficient, 2)


def _build_module_statistics(
    module: Module,
) -> tuple[ModuleStatistics, float | None]:
    assessments = sorted(
        module.assessments,
        key=lambda assessment: (assessment.assessment_date, assessment.id or 0),
    )
    scores = [assessment.score for assessment in assessments]
    average = _mean(scores)
    evolution = (
        scores[-1] - scores[-2]
        if len(scores) >= 2
        else None
    )
    total_study_duration = sum(
        session.duration_minutes for session in module.study_sessions
    )

    statistics = ModuleStatistics(
        id=module.id,
        name=module.name,
        code=module.code,
        coefficient=module.coefficient,
        assessment_count=len(assessments),
        study_session_count=len(module.study_sessions),
        average=round(average, 2) if average is not None else None,
        evolution=evolution,
        total_study_duration=total_study_duration,
        best_score=max(scores) if scores else None,
        lowest_score=min(scores) if scores else None,
    )
    return statistics, average


def calculate_module_average(
    db: Session,
    module_id: int,
    *,
    user_id: int,
    start_date: date | None = None,
    end_date: date | None = None,
) -> float | None:
    """Retourne la moyenne arithmétique du module, ou None sans évaluation."""
    with _database_operation(db):
        scores = db.scalars(
            select(Assessment.score).where(
                *_assessment_conditions(
                    user_id=user_id,
                    module_id=module_id,
                    start_date=start_date,
                    end_date=end_date,
                )
            )
        ).all()

    average = _mean(scores)
    return round(average, 2) if average is not None else None


def calculate_grade_evolution(
    db: Session,
    module_id: int,
    *,
    user_id: int,
    start_date: date | None = None,
    end_date: date | None = None,
) -> float | None:
    """Retourne la dernière note moins l'avant-dernière, ou None si insuffisant."""
    statement = (
        select(Assessment.score)
        .where(
            *_assessment_conditions(
                user_id=user_id,
                module_id=module_id,
                start_date=start_date,
                end_date=end_date,
            )
        )
        .order_by(Assessment.assessment_date.desc(), Assessment.id.desc())
        .limit(2)
    )
    with _database_operation(db):
        recent_scores = list(db.scalars(statement).all())

    if len(recent_scores) < 2:
        return None
    return recent_scores[0] - recent_scores[1]


def calculate_weighted_average(
    db: Session,
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> float | None:
    """Calcule la moyenne pondérée en ignorant les modules sans évaluation."""
    modules = _load_modules_with_assessments(
        db,
        user_id=user_id,
        module_id=module_id,
        start_date=start_date,
        end_date=end_date,
    )
    module_averages = (
        (
            module.coefficient,
            _mean([assessment.score for assessment in module.assessments]),
        )
        for module in modules
    )
    return _weighted_average(module_averages)


def calculate_total_study_duration(
    db: Session,
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> int:
    """Retourne les minutes de séances de révision correspondant aux filtres."""
    with _database_operation(db):
        total_duration = db.scalar(
            select(func.coalesce(func.sum(StudySession.duration_minutes), 0)).where(
                *_study_session_conditions(
                    user_id=user_id,
                    module_id=module_id,
                    start_date=start_date,
                    end_date=end_date,
                )
            )
        )
    return int(total_duration or 0)


def study_duration_to_hours_minutes(total_minutes: int) -> tuple[int, int]:
    """Convertit un total de minutes en couple (heures, minutes restantes)."""
    if total_minutes < 0:
        raise ValueError("La durée totale ne peut pas être négative.")
    return divmod(total_minutes, 60)


def get_module_statistics(
    db: Session,
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[ModuleStatistics]:
    """Retourne les indicateurs calculés pour chaque module dans la période."""
    modules = _load_modules_with_assessments(
        db,
        user_id=user_id,
        module_id=module_id,
        start_date=start_date,
        end_date=end_date,
    )
    return [_build_module_statistics(module)[0] for module in modules]


def get_general_statistics(
    db: Session,
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> GeneralStatistics:
    """Construit des statistiques globales filtrées sans inventer de valeurs."""
    modules = _load_modules_with_assessments(
        db,
        user_id=user_id,
        module_id=module_id,
        start_date=start_date,
        end_date=end_date,
    )
    module_statistics: list[ModuleStatistics] = []
    module_averages: list[tuple[float, float | None]] = []
    evolution: list[AssessmentEvolutionPoint] = []
    total_study_duration = 0
    total_study_sessions = 0

    for module in modules:
        statistics, unrounded_average = _build_module_statistics(module)
        module_statistics.append(statistics)
        module_averages.append((module.coefficient, unrounded_average))
        total_study_duration += statistics.total_study_duration
        total_study_sessions += statistics.study_session_count
        evolution.extend(
            AssessmentEvolutionPoint(
                id=assessment.id,
                title=assessment.title,
                assessment_date=assessment.assessment_date,
                score=assessment.score,
                module_id=module.id,
                module_name=module.name,
                study_duration=assessment.study_duration,
            )
            for assessment in module.assessments
        )

    evolution.sort(key=lambda point: (point.assessment_date, point.id))
    overall_average = _weighted_average(module_averages)
    study_hours, study_minutes = study_duration_to_hours_minutes(
        total_study_duration
    )
    return GeneralStatistics(
        total_modules=len(modules),
        total_assessments=sum(
            statistics.assessment_count for statistics in module_statistics
        ),
        total_study_sessions=total_study_sessions,
        overall_average=overall_average,
        total_study_duration=total_study_duration,
        study_hours=study_hours,
        study_minutes=study_minutes,
        modules=module_statistics,
        evolution=evolution,
    )
