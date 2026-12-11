"""Initialisation de la base et mise à niveau du schéma historique."""

from pathlib import Path

from alembic import command
from alembic.config import Config
from alembic.script import ScriptDirectory
from sqlalchemy import Engine, inspect, text

from app.core.config import settings
from app.database.base import Base
from app.database.connection import engine
from app.models import Assessment, Module, StudySession  # noqa: F401

_BACKEND_ROOT = Path(__file__).resolve().parents[2]


def _alembic_config() -> Config:
    """Construit la configuration Alembic du backend."""
    alembic_config = Config(str(_BACKEND_ROOT / "alembic.ini"))
    alembic_config.attributes["database_path"] = settings.database_path
    return alembic_config


def _head_revision() -> str:
    """Retourne la dernière révision connue des migrations."""
    script = ScriptDirectory.from_config(_alembic_config())
    head = script.get_current_head()
    if head is None:  # pragma: no cover - sauvegarde défensive
        raise RuntimeError("Aucune migration Alembic n'est disponible.")
    return head


def _stamp_head(target_engine: Engine) -> None:
    """Marque une base neuve comme déjà à jour sans rejouer l'historique."""
    with target_engine.begin() as connection:
        connection.execute(
            text(
                "CREATE TABLE IF NOT EXISTS alembic_version ("
                "version_num VARCHAR(32) NOT NULL, "
                "CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num))"
            )
        )
        connection.execute(text("DELETE FROM alembic_version"))
        connection.execute(
            text("INSERT INTO alembic_version (version_num) VALUES (:revision)"),
            {"revision": _head_revision()},
        )


def init_db(target_engine: Engine | None = None) -> None:
    """Crée une base neuve ou met à niveau une base historique.

    - Base vide : création du schéma courant puis marquage à la dernière
      révision Alembic, ce qui rend un ``alembic upgrade head`` ultérieur
      inoffensif.
    - Base historique (tables ``modules`` et ``assessments`` sans suivi
      Alembic) : application des migrations manquantes.
    """
    database_engine = target_engine if target_engine is not None else engine
    tables = set(inspect(database_engine).get_table_names())

    if not (tables - {"alembic_version"}):
        Base.metadata.create_all(bind=database_engine)
        _stamp_head(database_engine)
        return

    if target_engine is not None:
        Base.metadata.create_all(
            bind=database_engine,
            tables=[Module.__table__, Assessment.__table__],
        )
        return

    command.upgrade(_alembic_config(), "head")
