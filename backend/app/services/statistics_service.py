"""Service de statistiques filtrées réutilisant les calculs centralisés."""

from datetime import date

from sqlalchemy.orm import Session

from app.schemas.statistics import GeneralStatistics, ModuleStatistics
from app.services.calculation_service import (
    get_general_statistics,
    get_module_statistics,
)


class InvalidStatisticsPeriodError(Exception):
    """La date de début d'une période est postérieure à sa date de fin."""


class StatisticsModuleNotFoundError(Exception):
    """Le module demandé pour les statistiques n'existe pas."""


def validate_period(
    start_date: date | None,
    end_date: date | None,
) -> None:
    if start_date is not None and end_date is not None and start_date > end_date:
        raise InvalidStatisticsPeriodError(
            "La date de début doit précéder ou être égale à la date de fin."
        )


def get_statistics(
    db: Session,
    *,
    user_id: int,
    module_id: int | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> GeneralStatistics:
    """Calcule les indicateurs globaux sur le périmètre et la période."""
    validate_period(start_date, end_date)
    statistics = get_general_statistics(
        db,
        user_id=user_id,
        module_id=module_id,
        start_date=start_date,
        end_date=end_date,
    )
    if module_id is not None and statistics.total_modules == 0:
        raise StatisticsModuleNotFoundError(
            f"Le module {module_id} est introuvable."
        )
    return statistics


def get_modules_statistics(
    db: Session,
    *,
    user_id: int,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[ModuleStatistics]:
    """Retourne les statistiques de chaque module pour la période."""
    validate_period(start_date, end_date)
    return get_module_statistics(
        db,
        user_id=user_id,
        start_date=start_date,
        end_date=end_date,
    )


def get_module_statistics_by_id(
    db: Session,
    module_id: int,
    *,
    user_id: int,
    start_date: date | None = None,
    end_date: date | None = None,
) -> ModuleStatistics | None:
    """Retourne les statistiques d'un module ou None si le module manque."""
    validate_period(start_date, end_date)
    statistics = get_module_statistics(
        db,
        user_id=user_id,
        module_id=module_id,
        start_date=start_date,
        end_date=end_date,
    )
    return statistics[0] if statistics else None
