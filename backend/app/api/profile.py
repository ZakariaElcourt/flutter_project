"""Routes REST de gestion du profil étudiant."""

from fastapi.responses import FileResponse
import logging
import re
import uuid
from pathlib import Path
from typing import Annotated

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.security import get_current_user
from app.database.connection import get_db
from app.models import User
from app.schemas.student_profile import (
    StudentProfileCreate,
    StudentProfileResponse,
    StudentProfileUpdate,
)
from app.services import student_profile_service

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/profile", tags=["Profile"])

MAX_AVATAR_BYTES = 5 * 1024 * 1024
_AVATAR_SIGNATURES = {
    "png": b"\x89PNG\r\n\x1a\n",
    "jpeg": b"\xff\xd8\xff",
}
_AVATAR_URL_PREFIX = "/uploads/avatars/"


def _avatar_directory() -> Path:
    """Retourne (et crée) le dossier de stockage des avatars."""
    directory = settings.uploads_dir / "avatars"
    directory.mkdir(parents=True, exist_ok=True)
    return directory


def _detect_avatar_extension(data: bytes) -> str | None:
    """Détermine le format réel à partir des octets magiques."""
    for extension, signature in _AVATAR_SIGNATURES.items():
        if data.startswith(signature):
            return extension
    return None


def _reject_managed_avatar_override(
    avatar_url: str | None,
    *,
    current_avatar_url: str | None = None,
) -> None:
    """Les nouvelles références locales proviennent uniquement de l'upload."""
    if (
        avatar_url is not None
        and avatar_url.startswith(_AVATAR_URL_PREFIX)
        and avatar_url != current_avatar_url
    ):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="Utilisez l'envoi de fichier pour modifier un avatar local.",
        )


def _delete_local_avatar(avatar_url: str | None, user_id: int) -> None:
    """Supprime uniquement un fichier généré pour le propriétaire connecté."""
    if not avatar_url or not avatar_url.startswith(_AVATAR_URL_PREFIX):
        return
    filename = avatar_url[len(_AVATAR_URL_PREFIX) :]
    if re.fullmatch(rf"user_{user_id}_[0-9a-f]{{32}}\.(?:png|jpeg)", filename) is None:
        return

    directory = _avatar_directory().resolve()
    target = directory / filename
    if target.is_symlink() or target.resolve().parent != directory:
        return
    try:
        target.unlink(missing_ok=True)
    except OSError:
        # Le changement de profil est déjà enregistré ; ne pas exposer le chemin.
        logger.warning("Impossible de nettoyer un ancien fichier d'avatar.")


@router.get("/", response_model=StudentProfileResponse)
def read_profile(
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> StudentProfileResponse:
    """Retourne le profil unique ou 404 s'il n'a pas encore été créé."""
    profile = student_profile_service.get_student_profile(db, user.id)
    if profile is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Aucun profil étudiant n'a été créé.",
        )
    return profile


@router.post(
    "/",
    response_model=StudentProfileResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_profile(
    profile_data: StudentProfileCreate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> StudentProfileResponse:
    """Crée le profil unique de l'application."""
    _reject_managed_avatar_override(profile_data.avatar_url)
    return student_profile_service.create_student_profile(
        db,
        profile_data,
        user.id,
    )


@router.put("/", response_model=StudentProfileResponse)
def update_profile(
    profile_data: StudentProfileUpdate,
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> StudentProfileResponse:
    """Met à jour les champs transmis pour le profil existant."""
    existing = student_profile_service.get_student_profile(db, user.id)
    if existing is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Aucun profil étudiant n'a été créé.",
        )
    previous_avatar_url = existing.avatar_url
    _reject_managed_avatar_override(
        profile_data.avatar_url,
        current_avatar_url=previous_avatar_url,
    )

    profile = student_profile_service.update_student_profile(
        db,
        profile_data,
        user.id,
    )
    if profile is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Aucun profil étudiant n'a été créé.",
        )
    if "avatar_url" in profile_data.model_fields_set and profile.avatar_url != previous_avatar_url:
        _delete_local_avatar(previous_avatar_url, user.id)
    return profile


@router.post("/avatar", response_model=StudentProfileResponse)
async def upload_avatar(
    file: Annotated[UploadFile, File(description="Image PNG ou JPEG.")],
    user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db),
) -> StudentProfileResponse:
    """Enregistre une photo de profil PNG ou JPEG pour l'utilisateur."""
    profile = student_profile_service.get_student_profile(db, user.id)
    if profile is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Aucun profil étudiant n'a été créé.",
        )

    data = await file.read(MAX_AVATAR_BYTES + 1)
    await file.close()
    if len(data) > MAX_AVATAR_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_CONTENT_TOO_LARGE,
            detail="L'image ne doit pas dépasser 5 Mo.",
        )

    extension = _detect_avatar_extension(data)
    if extension is None:
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail="Le fichier doit être une image PNG ou JPEG.",
        )

    directory = _avatar_directory()
    filename = f"user_{user.id}_{uuid.uuid4().hex}.{extension}"
    target = directory / filename
    target.write_bytes(data)

    previous_url = profile.avatar_url
    updated = student_profile_service.update_student_profile(
        db,
        StudentProfileUpdate(
            avatar_url=f"{_AVATAR_URL_PREFIX}{filename}",
        ),
        user.id,
    )
    if updated is None:  # pragma: no cover - profil supprimé entre-temps
        target.unlink(missing_ok=True)
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Aucun profil étudiant n'a été créé.",
        )

    _delete_local_avatar(previous_url, user.id)
    return updated


avatar_router = APIRouter()


@avatar_router.get("/uploads/avatars/{filename}")
def private_avatar(filename: str, db: Annotated[Session, Depends(get_db)],
                   user: Annotated[User, Depends(get_current_user)]):
    profile = student_profile_service.get_student_profile(db, user.id)
    if (not re.fullmatch(rf"user_{user.id}_[a-f0-9]{{32}}\.(png|jpeg|jpg)", filename)
            or not profile or profile.avatar_url != _AVATAR_URL_PREFIX + filename):
        raise HTTPException(404)
    path = _avatar_directory() / filename
    if not path.is_file() or path.is_symlink():
        raise HTTPException(404)
    return FileResponse(path, headers={"Cache-Control": "private, no-store",
                                       "X-Content-Type-Options": "nosniff"})
