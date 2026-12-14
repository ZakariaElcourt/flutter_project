import io
import json

import pytest

from app.services import chat_provider


def test_gemini_request_uses_api_gemini_and_only_google(monkeypatch):
    monkeypatch.setenv("API_GEMINI", "test-only-not-a-key")
    monkeypatch.setenv("LLM_BASE_URL", "http://127.0.0.1:11434/v1")
    monkeypatch.setenv("GEMINI_MODEL", "gemini-3.1-flash-lite")

    class Stub:
        def open(self, request, timeout):
            assert request.full_url == (
                "https://generativelanguage.googleapis.com/v1beta/models/"
                "gemini-3.1-flash-lite:generateContent"
            )
            assert request.get_header("X-goog-api-key") == "test-only-not-a-key"
            body = json.loads(request.data)
            assert body["systemInstruction"]["parts"][0]["text"] == "system"
            assert body["contents"][-1]["parts"][0]["text"] == "question"
            return io.BytesIO(b'{"candidates":[{"content":{"parts":[{"text":"ok"}]}}]}')

    monkeypatch.setattr(chat_provider, "build_opener", lambda *_: Stub())
    assert chat_provider.complete("system", "question", []) == "ok"


def test_missing_key_is_actionable(monkeypatch):
    monkeypatch.delenv("API_GEMINI", raising=False)
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    with pytest.raises(chat_provider.ChatUnavailable, match="API_GEMINI"):
        chat_provider.complete("system", "question", [])

@pytest.mark.parametrize("finish,parts,expected", [
    ("STOP", [{"text": "Réponse complète."}], "Réponse complète."),
    ("MAX_TOKENS", [{"text": "Début de réponse"}],
        "Début de réponse\n\nRéponse interrompue : limite de longueur atteinte."),
    ("MAX_TOKENS", [{"thought": True, "text": "Texte interne invisible"}], None),
])
def test_length_budget_and_truncation_do_not_retry(monkeypatch, finish, parts, expected):
    monkeypatch.setenv("API_GEMINI", "test-only-not-a-key")
    monkeypatch.delenv("LLM_MAX_TOKENS", raising=False)
    monkeypatch.setenv("LLM_TEMPERATURE", "0.2")
    calls = []

    class Stub:
        def open(self, request, timeout):
            calls.append(json.loads(request.data))
            return io.BytesIO(json.dumps({"candidates": [{"finishReason": finish,
                              "content": {"parts": parts}}]}).encode())

    monkeypatch.setattr(chat_provider, "build_opener", lambda *_: Stub())
    if expected is None:
        with pytest.raises(chat_provider.ChatUnavailable, match="limite de longueur"):
            chat_provider.complete("system", "question", [])
    else:
        assert chat_provider.complete("system", "question", []) == expected
    assert len(calls) == 1
    assert calls[0]["generationConfig"] == {"maxOutputTokens": 1024, "temperature": 0.2}

