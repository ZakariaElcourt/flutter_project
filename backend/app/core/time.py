"""Helpers temporels partagés par les modèles."""

from datetime import datetime, timezone


def utc_now_naive() -> datetime:
    """Retourne l'heure UTC naïve conservée par les colonnes SQLite existantes."""
    return datetime.now(timezone.utc).replace(tzinfo=None)
