"""Opérations métier et accès aux données des modules."""

from collections.abc import Iterator
from contextlib import contextmanager

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import Session

from app.models import Assessment, Module
from app.schemas.module import ModuleCreate, ModuleUpdate


class DuplicateModuleCodeError(Exception):
    """Un autre module utilise déjà ce code."""


class ModuleDatabaseError(Exception):
    """Une opération sur les modules a échoué en base de données."""


@contextmanager
def _database_operation(
    db: Session,
    *,
    module_code: str | None = None,
) -> Iterator[None]:
    """Annule la transaction et traduit les erreurs SQLAlchemy."""
    try:
        yield
    except IntegrityError as exc:
        db.rollback()
        orig_msg = str(exc.orig)
        if module_code is not None and (
            "UNIQUE constraint failed: modules.user_id, modules.code" in orig_msg
            or "UNIQUE constraint failed: modules.code" in orig_msg
        ):
            raise DuplicateModuleCodeError(
                f"Le code de module « {module_code} » est déjà utilisé."
            ) from exc
        raise ModuleDatabaseError("Échec d'une contrainte en base de données.") from exc
    except SQLAlchemyError as exc:
        db.rollback()
        raise ModuleDatabaseError("Échec d'une opération en base de données.") from exc


def get_all_modules(db: Session, user_id: int) -> list[tuple[Module, float | None]]:
    """Charge les moyennes en une requête, y compris les modules sans note."""
    with _database_operation(db):
        statement = (
            select(Module, func.avg(Assessment.score))
            .outerjoin(
                Assessment,
                (Assessment.module_id == Module.id) & (Assessment.user_id == user_id),
            )
            .where(Module.user_id == user_id)
            .group_by(Module.id)
            .order_by(Module.id)
        )
        return [(module, average) for module, average in db.execute(statement)]


def get_module_by_id(
    db: Session,
    module_id: int,
    user_id: int,
) -> Module | None:
    """Retourne un module ou None s'il n'existe pas."""
    with _database_operation(db):
        return db.scalar(
            select(Module).where(
                Module.id == module_id,
                Module.user_id == user_id,
            )
        )


def create_module(
    db: Session,
    module_data: ModuleCreate,
    user_id: int,
) -> Module:
    """Crée un module après vérification de l'unicité de son code."""
    with _database_operation(db, module_code=module_data.code):
        existing_module_id = db.scalar(
            select(Module.id).where(
                Module.code == module_data.code,
                Module.user_id == user_id,
            )
        )
        if existing_module_id is not None:
            raise DuplicateModuleCodeError(
                f"Le code de module « {module_data.code} » est déjà utilisé."
            )

        module = Module(**module_data.model_dump(), user_id=user_id)
        db.add(module)
        db.commit()
        db.refresh(module)
        return module


def update_module(
    db: Session,
    module_id: int,
    module_data: ModuleUpdate,
    user_id: int,
) -> Module | None:
    """Applique les champs fournis et retourne None si le module est absent."""
    changes = module_data.model_dump(exclude_unset=True)

    with _database_operation(
        db,
        module_code=changes.get("code"),
    ):
        module = db.scalar(
            select(Module).where(
                Module.id == module_id,
                Module.user_id == user_id,
            )
        )
        if module is None:
            return None

        new_code = changes.get("code")
        if new_code is not None and new_code != module.code:
            existing_module_id = db.scalar(
                select(Module.id).where(
                    Module.code == new_code,
                    Module.id != module_id,
                    Module.user_id == user_id,
                )
            )
            if existing_module_id is not None:
                raise DuplicateModuleCodeError(
                    f"Le code de module « {new_code} » est déjà utilisé."
                )

        for field, value in changes.items():
            setattr(module, field, value)

        if changes:
            db.commit()
            db.refresh(module)
        return module


def delete_module(db: Session, module_id: int, user_id: int) -> Module | None:
    """Supprime un module existant et ses évaluations associées."""
    with _database_operation(db):
        module = db.scalar(
            select(Module).where(
                Module.id == module_id,
                Module.user_id == user_id,
            )
        )
        if module is None:
            return None

        db.delete(module)
        db.commit()
        return module
