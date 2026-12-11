"""Moteur de règles pédagogiques explicables, sans modèle ML."""

from datetime import date, datetime, timezone

from sqlalchemy.orm import Session

from app.schemas.recommendation import (
    RecommendationCategory,
    RecommendationPriority,
    RecommendationResponse,
    RecommendationSummary,
    RecommendationsResult,
)
from app.services.calculation_service import get_module_statistics
from app.services.statistics_service import validate_period


class RecommendationModuleNotFoundError(Exception):
    """Le module demandé pour les recommandations n'existe pas."""


_PRIORITY_ORDER: dict[RecommendationPriority, int] = {
    "HIGH": 3,
    "MEDIUM": 2,
    "LOW": 1,
    "INFO": 0,
}


def _recommendation_for_module(
    *,
    module_id: int,
    module_name: str,
    average: float | None,
    trend: float | None,
    assessment_count: int,
    generated_at: datetime,
) -> RecommendationResponse | None:
    reasons: list[str] = []
    reason_codes: list[str] = []
    priorities: list[RecommendationPriority] = []

    if average is None:
        reason_codes.append("NO_GRADES")
        reasons.append(
            "Aucune évaluation n'est enregistrée; une moyenne fiable "
            "ne peut pas encore être calculée."
        )
        priorities.append("INFO")
    elif average < 10:
        reason_codes.append("BELOW_TEN")
        reasons.append(
            f"La moyenne actuelle est de {average:.2f}/20, sous le seuil de 10/20."
        )
        priorities.append("HIGH")
    elif average < 12:
        reason_codes.append("BELOW_TWELVE")
        reasons.append(
            f"La moyenne actuelle est de {average:.2f}/20, entre 10/20 et 12/20."
        )
        priorities.append("MEDIUM")

    if trend is not None and trend < 0:
        reason_codes.append("DECLINE")
        reasons.append(
            f"La dernière note baisse de {abs(trend):.2f} point(s) "
            f"par rapport à la précédente (tendance {trend:+.2f})."
        )
        priorities.append("HIGH" if trend <= -3 else "MEDIUM")

    if assessment_count == 1:
        reason_codes.append("ONE_GRADE")
        reasons.append(
            "Une seule évaluation est disponible; davantage d'évaluations "
            "sont nécessaires pour suivre l'évolution."
        )
        priorities.append("INFO")

    if (
        average is not None
        and average >= 14
        and trend is not None
        and trend >= 0
    ):
        reason_codes.append("PROGRESS")
        reasons.append(
            f"La moyenne est de {average:.2f}/20 et la tendance est stable "
            f"ou positive ({trend:+.2f})."
        )
        priorities.append("LOW")

    if not reasons:
        return None

    priority = max(priorities, key=_PRIORITY_ORDER.__getitem__)
    if average is None:
        category: RecommendationCategory = "INSUFFICIENT_DATA"
        title = "Données insuffisantes"
        message = (
            "Ajoutez une première évaluation pour établir une moyenne "
            "et commencer le suivi du module."
        )
    elif trend is not None and trend < 0:
        category = "DECLINE"
        title = "Baisse des résultats"
        message = (
            "Revoyez les notions des dernières évaluations et planifiez "
            "une séance de révision ciblée."
        )
    elif average < 12:
        category = "PERFORMANCE"
        title = "Renforcer les acquis"
        message = (
            "Identifiez les notions difficiles et répartissez des révisions "
            "ciblées avant la prochaine évaluation."
        )
    elif (
        average >= 14
        and trend is not None
        and trend >= 0
    ):
        category = "PROGRESS"
        title = "Poursuivre les efforts"
        message = (
            "Maintenez votre rythme de travail et continuez à consolider "
            "les acquis du module."
        )
    else:
        category = "INSUFFICIENT_DATA"
        title = "Évolution à confirmer"
        message = (
            "Ajoutez d'autres évaluations pour obtenir un suivi plus fiable "
            "de l'évolution du module."
        )

    return RecommendationResponse(
        id=module_id,
        module_name=module_name,
        priority=priority,
        category=category,
        title=title,
        message=message,
        reasons=reasons,
        reason_codes=reason_codes,
        average=average,
        trend=trend,
        generated_at=generated_at,
    )


def _build_summary(
    recommendations: list[RecommendationResponse],
) -> RecommendationSummary:
    return RecommendationSummary(
        total_recommendations=len(recommendations),
        high_priority_count=sum(
            item.priority == "HIGH" for item in recommendations
        ),
        medium_priority_count=sum(
            item.priority == "MEDIUM" for item in recommendations
        ),
        low_priority_count=sum(
            item.priority == "LOW" for item in recommendations
        ),
        info_count=sum(item.priority == "INFO" for item in recommendations),
    )


def generate_recommendations(
    db: Session,
    user_id: int,
    module_id: int | None = None,
    *,
    start_date: date | None = None,
    end_date: date | None = None,
) -> RecommendationsResult:
    """Calcule au plus une recommandation explicable par module."""
    validate_period(start_date, end_date)
    module_statistics = get_module_statistics(
        db,
        user_id=user_id,
        module_id=module_id,
        start_date=start_date,
        end_date=end_date,
    )
    if module_id is not None and not module_statistics:
        raise RecommendationModuleNotFoundError(
            f"Le module {module_id} est introuvable."
        )

    generated_at = datetime.now(timezone.utc)
    recommendations = [
        recommendation
        for statistics in module_statistics
        if (
            recommendation := _recommendation_for_module(
                module_id=statistics.id,
                module_name=statistics.name,
                average=statistics.average,
                trend=statistics.evolution,
                assessment_count=statistics.assessment_count,
                generated_at=generated_at,
            )
        )
        is not None
    ]
    recommendations.sort(
        key=lambda item: _PRIORITY_ORDER[item.priority],
        reverse=True,
    )

    return RecommendationsResult(
        recommendations=recommendations,
        summary=_build_summary(recommendations),
    )
