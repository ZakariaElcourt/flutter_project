"""Gemini REST adapter. Credentials remain in FastAPI and go only to Google."""
import json
import math
import os
import re
from urllib.error import HTTPError, URLError
from urllib.request import HTTPRedirectHandler, Request, build_opener

_GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models"
_TRUNCATION_NOTICE = "Réponse interrompue : limite de longueur atteinte."


class ChatUnavailable(Exception):
    def __init__(self, message: str, status: int = 503):
        super().__init__(message)
        self.status = status


class _NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def provider() -> tuple[str, str, bool]:
    model = (os.getenv("GEMINI_MODEL") or "gemini-3.1-flash-lite").strip()
    if not re.fullmatch(r"gemini-[a-z0-9][a-z0-9.-]{0,75}", model):
        raise ChatUnavailable("Le réglage GEMINI_MODEL doit contenir un nom de modèle Gemini valide.")
    return _GEMINI_URL, model, False


def complete(system: str, question: str, history: list[dict], *, json_mode: bool = False) -> str:
    base, model, _ = provider()
    key = os.getenv("API_GEMINI", "").strip() or os.getenv("GEMINI_API_KEY", "").strip()
    if not key:
        raise ChatUnavailable("Ajoute API_GEMINI dans backend/.env, puis redémarre FastAPI.")
    try:
        timeout = float(os.getenv("LLM_TIMEOUT", "45"))
        temperature = float(os.getenv("LLM_TEMPERATURE", "0.2"))
        limit = min(max(int(os.getenv("LLM_MAX_TOKENS", "1024")), 32), 2048)
        if not all(map(math.isfinite, (timeout, temperature))):
            raise ValueError("non-finite configuration")
        timeout = min(max(timeout, 2.0), 85.0)
        temperature = min(max(temperature, 0.0), 1.0)
    except ValueError as exc:
        raise ChatUnavailable("Réglages du chatbot non valides.") from exc
    turns = [
        {"role": "model" if row["role"] == "assistant" else "user", "parts": [{"text": row["content"]}]}
        for row in history[-8:] if row.get("role") in {"assistant", "user"}
    ]
    turns.append({"role": "user", "parts": [{"text": question}]})
    payload = {
        "systemInstruction": {"parts": [{"text": system}]},
        "contents": turns,
        "generationConfig": {"maxOutputTokens": limit, "temperature": temperature},
    }
    if json_mode:
        payload["generationConfig"].update(responseMimeType="application/json", maxOutputTokens=4096)
    req = Request(
        f"{base}/{model}:generateContent",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json", "x-goog-api-key": key},
        method="POST",
    )
    try:
        with build_opener(_NoRedirect()).open(req, timeout=timeout) as response:
            data = json.loads(response.read(1024 * 1024))
        candidates = data.get("candidates", [])
        if not candidates or candidates[0].get("finishReason") in {"SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST"}:
            raise ChatUnavailable("Gemini n’a pas fourni de réponse à cette demande.")
        candidate = candidates[0]
        truncated = candidate.get("finishReason") == "MAX_TOKENS"
        parts = candidate.get("content", {}).get("parts", [])
        answer = "\n".join(
            p["text"] for p in parts if isinstance(p, dict) and not p.get("thought") and isinstance(p.get("text"), str)
        ).strip()
        if not answer:
            if truncated:
                raise ChatUnavailable("Gemini a atteint la limite de longueur avant de fournir une réponse.")
            raise ChatUnavailable("Gemini n’a pas renvoyé de texte pour cette demande.")
        if json_mode:
            if truncated or len(answer) > 24000:
                raise ChatUnavailable("Réponse incomplète. Essaie un PDF plus court.")
            return answer
        if truncated:
            suffix = "\n\n" + _TRUNCATION_NOTICE
            return answer[:8000 - len(suffix)].rstrip() + suffix
        return answer[:8000]
    except HTTPError as exc:
        if exc.code == 429:
            raise ChatUnavailable("Le quota Gemini est atteint. Réessaie plus tard.", 429) from exc
        messages = {
            400: "Gemini a rejeté la requête. Vérifie son format, les paramètres et la clé.",
            401: "Gemini a refusé l’authentification. Vérifie la clé côté serveur.",
            403: "Accès à Gemini refusé. Vérifie les autorisations du projet.",
            404: "Modèle Gemini introuvable. Vérifie GEMINI_MODEL et sa disponibilité.",
        }
        if exc.code in messages:
            raise ChatUnavailable(messages[exc.code]) from exc
        raise ChatUnavailable("Gemini est temporairement indisponible.") from exc
    except TimeoutError as exc:
        raise ChatUnavailable("Délai de réponse de Gemini dépassé. Réessaie.") from exc
    except (URLError, AttributeError, ValueError, KeyError, IndexError, TypeError) as exc:
        raise ChatUnavailable("Gemini ne répond pas. Vérifie la connexion Internet ou réessaie.") from exc
