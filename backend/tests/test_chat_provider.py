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
