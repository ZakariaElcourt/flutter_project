"""Point d'entrée de l'API FastAPI."""

import logging
from contextlib import asynccontextmanager
from typing import AsyncIterator

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from app.api.profile import avatar_router

from app.api.auth import router as auth_router
from app.api.revision import router as revision_router
from app.api.chat import router as chat_router
from app.api.ai import router as ai_router
from app.api.assessments import router as assessments_router
from app.api.dashboard import router as dashboard_router
from app.api.modules import router as modules_router
from app.api.preferences import router as preferences_router
from app.api.profile import router as profile_router
from app.api.recommendations import router as recommendations_router
from app.api.statistics import router as statistics_router
from app.api.study_sessions import router as study_sessions_router
from app.core.config import settings
from app.database.init_db import init_db
from app.ml.prediction.ml_service import (
    AIModuleNotFoundError,
    MLModelLoadError,
    MLModelPersistenceError,
)
from app.services.calculation_service import CalculationDatabaseError
from app.services.module_service import (
    DuplicateModuleError,
    ModuleDatabaseError,
)
from app.services.recommendation_service import RecommendationModuleNotFoundError
from app.services.assessment_service import (
    AssessmentDatabaseError,
    AssessmentModuleNotFoundError,
)
from app.services.statistics_service import (
    InvalidStatisticsPeriodError,
    StatisticsModuleNotFoundError,
)
from app.services.student_profile_service import (
    StudentProfileAlreadyExistsError,
    StudentProfileDatabaseError,
)
from app.services.user_preferences_service import (
    PreferencesAlreadyExistsError,
    PreferencesDatabaseError,
    PreferencesProfileNotFoundError,
)
from app.services.study_session_service import (
    StudySessionDatabaseError,
    StudySessionModuleNotFoundError,
)

logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    """Initialise la base avant de servir les requêtes."""
    init_db()
    yield


app = FastAPI(
    title=settings.app_title,
    description=settings.app_description,
    version=settings.app_version,
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=list(settings.cors_origins),
    allow_origin_regex=settings.cors_origin_regex,
    allow_credentials=False,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE"],
    allow_headers=["Content-Type", "Authorization"],
)

settings.uploads_dir.mkdir(parents=True, exist_ok=True)
app.include_router(avatar_router)

app.include_router(modules_router)
app.include_router(auth_router)
app.include_router(revision_router)
app.include_router(chat_router)
app.include_router(preferences_router)
app.include_router(profile_router)
app.include_router(assessments_router)
app.include_router(dashboard_router)
app.include_router(statistics_router)
app.include_router(recommendations_router)
app.include_router(ai_router)
app.include_router(study_sessions_router)


_VALIDATION_MESSAGES = {
    "missing": "Ce champ est obligatoire.",
    "string_type": "Une valeur de type texte est attendue.",
    "string_too_short": "La valeur est trop courte.",
    "string_too_long": "La valeur est trop longue.",
    "int_type": "Un entier est attendu.",
    "int_parsing": "Un entier est attendu.",
    "float_parsing": "Un nombre est attendu.",
    "greater_than": "Le nombre est trop petit.",
    "greater_than_equal": "Le nombre est trop petit.",
    "less_than": "Le nombre est trop grand.",
    "less_than_equal": "Le nombre est trop grand.",
    "json_invalid": "Le format JSON est invalide.",
}


@app.exception_handler(RequestValidationError)
async def request_validation_error_handler(
    _: Request,
    exc: RequestValidationError,
) -> JSONResponse:
    """Expose seulement les métadonnées utiles, sans valeurs ou messages bruts."""
    detail = [
        {
            "type": error["type"],
            "loc": list(error["loc"]),
            "msg": _VALIDATION_MESSAGES.get(error["type"], "La valeur est invalide."),
        }
        for error in exc.errors()
    ]
    # Ne pas journaliser le corps, les erreurs Pydantic brutes ou leur contexte.
    return JSONResponse(status_code=422, content={"detail": detail})


@app.exception_handler(StudentProfileAlreadyExistsError)
async def student_profile_exists_handler(
    _: Request,
    exc: StudentProfileAlreadyExistsError,
) -> JSONResponse:
    """Convertit une tentative de second profil en réponse HTTP 409."""
    return JSONResponse(
        status_code=409,
        content={"detail": str(exc)},
    )


@app.exception_handler(PreferencesProfileNotFoundError)
async def preferences_profile_not_found_handler(
    _: Request,
    exc: PreferencesProfileNotFoundError,
) -> JSONResponse:
    """Convertit l'absence du profil parent en réponse HTTP 404."""
    return JSONResponse(
        status_code=404,
        content={"detail": str(exc)},
    )


@app.exception_handler(PreferencesAlreadyExistsError)
async def preferences_already_exists_handler(
    _: Request,
    exc: PreferencesAlreadyExistsError,
) -> JSONResponse:
    """Convertit un doublon de préférences en réponse HTTP 409."""
    return JSONResponse(
        status_code=409,
        content={"detail": str(exc)},
    )


@app.exception_handler(PreferencesDatabaseError)
async def preferences_database_error_handler(
    _: Request,
    exc: PreferencesDatabaseError,
) -> JSONResponse:
    """Retourne une erreur explicite sans exposer les détails SQL internes."""
    logger.error(
        "Échec d'une opération sur les préférences étudiant.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={
            "detail": "Erreur lors de l'accès aux préférences en base de données."
        },
    )


@app.exception_handler(StudentProfileDatabaseError)
async def student_profile_database_error_handler(
    _: Request,
    exc: StudentProfileDatabaseError,
) -> JSONResponse:
    """Retourne une erreur explicite sans exposer les détails SQL internes."""
    logger.error(
        "Échec d'une opération sur le profil étudiant.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={
            "detail": "Erreur lors de l'accès au profil étudiant en base de données."
        },
    )


@app.exception_handler(StudySessionModuleNotFoundError)
async def study_session_module_not_found_handler(
    _: Request,
    exc: StudySessionModuleNotFoundError,
) -> JSONResponse:
    """Convertit l'absence du module parent en réponse HTTP 404."""
    return JSONResponse(
        status_code=404,
        content={"detail": str(exc)},
    )


@app.exception_handler(StudySessionDatabaseError)
async def study_session_database_error_handler(
    _: Request,
    exc: StudySessionDatabaseError,
) -> JSONResponse:
    """Retourne une erreur explicite sans exposer les détails SQL internes."""
    logger.error(
        "Échec d'une opération sur les séances de révision.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={
            "detail": "Erreur lors de l'accès aux séances de révision en base de données."
        },
    )


@app.exception_handler(DuplicateModuleError)
async def duplicate_module_handler(
    _: Request,
    exc: DuplicateModuleError,
) -> JSONResponse:
    """Convertit un conflit d'unicité en réponse HTTP 409."""
    return JSONResponse(
        status_code=409,
        content={"detail": str(exc)},
    )


@app.exception_handler(ModuleDatabaseError)
async def module_database_error_handler(
    _: Request,
    exc: ModuleDatabaseError,
) -> JSONResponse:
    """Retourne une erreur explicite sans exposer les détails SQL internes."""
    logger.error(
        "Échec d'une opération sur les modules.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={"detail": "Erreur lors de l'accès aux modules en base de données."},
    )


@app.exception_handler(AssessmentModuleNotFoundError)
async def assessment_module_not_found_handler(
    _: Request,
    exc: AssessmentModuleNotFoundError,
) -> JSONResponse:
    """Convertit l'absence du module parent en réponse HTTP 404."""
    return JSONResponse(
        status_code=404,
        content={"detail": str(exc)},
    )


@app.exception_handler(AssessmentDatabaseError)
async def assessment_database_error_handler(
    _: Request,
    exc: AssessmentDatabaseError,
) -> JSONResponse:
    """Retourne une erreur explicite sans exposer les détails SQL internes."""
    logger.error(
        "Échec d'une opération sur les évaluations.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={
            "detail": "Erreur lors de l'accès aux évaluations en base de données."
        },
    )


@app.exception_handler(InvalidStatisticsPeriodError)
async def invalid_statistics_period_handler(
    _: Request,
    exc: InvalidStatisticsPeriodError,
) -> JSONResponse:
    """Convertit une période incohérente en réponse HTTP 422."""
    return JSONResponse(
        status_code=422,
        content={"detail": str(exc)},
    )


@app.exception_handler(StatisticsModuleNotFoundError)
async def statistics_module_not_found_handler(
    _: Request,
    exc: StatisticsModuleNotFoundError,
) -> JSONResponse:
    """Convertit l'absence du module demandé en réponse HTTP 404."""
    return JSONResponse(
        status_code=404,
        content={"detail": str(exc)},
    )


@app.exception_handler(RecommendationModuleNotFoundError)
async def recommendation_module_not_found_handler(
    _: Request,
    exc: RecommendationModuleNotFoundError,
) -> JSONResponse:
    """Convertit l'absence du module demandé en réponse HTTP 404."""
    return JSONResponse(
        status_code=404,
        content={"detail": str(exc)},
    )


@app.exception_handler(AIModuleNotFoundError)
async def ai_module_not_found_handler(
    _: Request,
    exc: AIModuleNotFoundError,
) -> JSONResponse:
    """Convertit l'absence du module demandé en réponse HTTP 404."""
    return JSONResponse(
        status_code=404,
        content={"detail": str(exc)},
    )


@app.exception_handler(MLModelLoadError)
async def ml_model_load_error_handler(
    _: Request,
    exc: MLModelLoadError,
) -> JSONResponse:
    """Signale explicitement un modèle sauvegardé illisible ou invalide."""
    logger.error(
        "Impossible de charger un modèle ML.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={"detail": str(exc)},
    )


@app.exception_handler(MLModelPersistenceError)
async def ml_model_persistence_error_handler(
    _: Request,
    exc: MLModelPersistenceError,
) -> JSONResponse:
    """Signale explicitement un échec de sauvegarde d'un modèle entraîné."""
    logger.error(
        "Impossible de sauvegarder un modèle ML.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={"detail": str(exc)},
    )


@app.exception_handler(CalculationDatabaseError)
async def calculation_database_error_handler(
    _: Request,
    exc: CalculationDatabaseError,
) -> JSONResponse:
    """Signale explicitement les erreurs SQL lors des calculs."""
    logger.error(
        "Échec du calcul des statistiques.",
        exc_info=(type(exc.__cause__), exc.__cause__, exc.__cause__.__traceback__)
        if exc.__cause__ is not None
        else None,
    )
    return JSONResponse(
        status_code=500,
        content={"detail": "Impossible de charger les données statistiques."},
    )


@app.get("/", tags=["health"])
async def root() -> dict[str, str]:
    """Retourne un message de bienvenue."""
    return {"message": "Bienvenue sur AI Learning Dashboard API"}


@app.get("/health", tags=["health"])
async def health() -> dict[str, str]:
    """Indique que le serveur répond."""
    return {"status": "ok"}
