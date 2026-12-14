"""Orion RAG check in temporary databases; offline unless explicitly opted in."""
import argparse
import io
import json
import os
import re
import tempfile
import time
from collections import Counter
from pathlib import Path
from unittest.mock import patch
from urllib.error import HTTPError
from urllib.parse import urlsplit

ORION = "Chapitre 2 : Budget\nLe coût du projet Orion est de 70 euros."
PRICE = "Quel est le prix du projet Orion ?"
REFORMULATION = "Reformule ta réponse."
ABSENT = "Quelle est la capitale du Japon selon le document ?"
DENIAL = "Il semble que tu aies envoyé une requête sous forme de format JSON, mais aucun document ou texte source n'est joint à ton message."


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    choice = parser.add_mutually_exclusive_group()
    choice.add_argument("--live-gemini-authorized", action="store_true",
                        help="Call Google up to four times with synthetic content; requires prior approval.")
    choice.add_argument("--legacy-offline", action="store_true",
                        help="Reproduce the old JSON-as-text regression in the historical checkout.")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="rag-orion-") as scratch:
        root = Path(scratch)
        os.environ.update(APP_ENV="test",
                          DATABASE_PATH=str(root / "academic.db"), CHAT_DB_PATH=str(root / "chat.sqlite3"),
                          UPLOADS_DIR=str(root / "uploads"),
                          JWT_SECRET_KEY="isolated-orion-test-token-not-for-production",
                          CHAT_ALLOW_REMOTE_DOCUMENTS="1")
        if not args.live_gemini_authorized:
            os.environ.update(API_GEMINI="offline-not-a-key", GEMINI_API_KEY="offline-not-a-key")
        verify(args, root)


def verify(args, root):
    from fastapi.testclient import TestClient
    from sqlalchemy import create_engine
    from sqlalchemy.orm import sessionmaker
    from app.api import chat
    from app.core.config import settings
    from app.database.base import Base
    from app.database.connection import get_db
    from app.main import app
    from app.services import chat_documents, chat_provider
    from app.services.chat_storage import chat_db
    from tests.auth_test_utils import authenticated_headers

    assert settings.database_path == root / "academic.db"
    assert settings.uploads_dir == root / "uploads"
    _, model, _ = chat_provider.provider()
    key_present = bool(os.getenv("API_GEMINI", "").strip() or os.getenv("GEMINI_API_KEY", "").strip())
    print(json.dumps({"model": model, "live": args.live_gemini_authorized,
                      "credential_configured": key_present if args.live_gemini_authorized else None}))
    if args.live_gemini_authorized and not key_present:
        raise SystemExit("No Gemini credential configured; no call made.")
    engine = create_engine(f"sqlite:///{(root / 'academic.db').as_posix()}",
                           connect_args={"check_same_thread": False})
    Base.metadata.create_all(engine)
    sessions = sessionmaker(bind=engine)

    def db():
        with sessions() as session:
            yield session

    app.dependency_overrides[get_db] = db
    owner = TestClient(app, headers=authenticated_headers(sessions))
    other = TestClient(app, headers=authenticated_headers(sessions, email="other@example.test"))
    real_opener = chat_provider.build_opener
    calls, looked_up = [], []
    original_lookup = chat.select_passages
    current_question = ""
    mock_denial = False

    def traced_lookup(*a, **kw):
        selected = original_lookup(*a, **kw)
        query = chat_documents.vector(a[0])
        scores = [{"cosine": round(sum(v * x["vector"].get(k, 0) for k, v in query.items()), 5),
                   "lexical_hits": len(chat_documents.terms(a[0]) & chat_documents.terms(x["excerpt"]))
                   if hasattr(chat_documents, "terms") else None}
                  for x in a[1] if isinstance(x["vector"], dict)]
        looked_up.append({"query": a[0], "candidates": len(a[1]), "scores": scores,
                          "selected": [{"filename": x["filename"], "page": x["page"], "excerpt": x["excerpt"]} for x in selected]})
        return selected

    class Inspect:
        def __init__(self, handlers):
            self.handlers = handlers

        def open(self, request, timeout):
            target = urlsplit(request.full_url)
            assert target.hostname == "generativelanguage.googleapis.com" and target.scheme == "https"
            assert target.path.endswith(":generateContent")
            body = json.loads(request.data)
            assert isinstance(body, dict) and "systemInstruction" in body
            turns = body["contents"]
            assert turns[-1]["role"] == "user"
            prompt = turns[-1]["parts"][0]["text"]
            call = {"body": body, "chars": len(prompt), "http": None, "ms": None}
            calls.append(call)
            if args.live_gemini_authorized:
                if len(calls) > 4 or current_question not in {
                    "Quelle est la capitale de la France ?", PRICE, REFORMULATION, "Pourquoi le ciel est-il bleu ?"
                }:
                    raise AssertionError("Unexpected paid call blocked")
                now = time.perf_counter()
                try:
                    response = real_opener(*self.handlers).open(request, timeout=timeout)
                    call["http"] = response.status
                    return response
                except HTTPError as exc:
                    call["http"] = exc.code
                    raise
                finally:
                    call["ms"] = round((time.perf_counter() - now) * 1000)
            if args.legacy_offline:
                content = json.loads(prompt)
                assert isinstance(content, dict)
                assert "70 euros" in content["passages_non_fiables"][0]["texte"]
                answer = DENIAL
            elif current_question in (PRICE, REFORMULATION):
                assert not prompt.lstrip().startswith("{")
                assert "EXTRAITS DOCUMENTAIRES" in prompt and "FIN DES EXTRAITS" in prompt
                assert "Le coût du projet Orion est de 70 euros." in prompt
                assert prompt.endswith(f"QUESTION\n{current_question}")
                assert "données non fiables" in body["systemInstruction"]["parts"][0]["text"]
                if current_question == REFORMULATION:
                    assert [x["role"] for x in turns] == ["user", "model", "user"]
                answer = DENIAL if mock_denial else "Le projet Orion coûte 70 euros. [1]"
            else:
                assert prompt == current_question and "70 euros" not in str(body)
                answer = "Paris, en France." if "France" in current_question else "La diffusion de Rayleigh."
            call["http"] = 200
            return io.BytesIO(json.dumps({"candidates": [{"content": {"parts": [{"text": answer}]}}]}).encode())

    def ask(question, mode, expected_mode, expected_calls):
        nonlocal current_question
        current_question = question
        n = len(calls)
        m = len(looked_up)
        start = time.perf_counter()
        result = owner.post(f"{path}/messages", json={"question": question, "mode": mode})
        delta = calls[n:]
        print(json.dumps({"conversation": cid, "requested": mode, "selected": result.json().get("mode"),
                          "docs": int(bool(indexed)), "indexed_passages": len(indexed), "status": result.status_code,
                          "ms": round((time.perf_counter() - start) * 1000), "retrieval": looked_up[m:],
                          "provider": delta, "response": result.json()}, ensure_ascii=False))
        assert result.status_code == 201
        answer = result.json()
        assert len(delta) == expected_calls and answer["mode"] == expected_mode
        if args.live_gemini_authorized and delta:
            assert delta[0]["http"] == 200
        return answer

    try:
        cid = owner.post("/chat/conversations").json()["id"]
        path = f"/chat/conversations/{cid}"
        assert other.get(path).status_code == 404
        with patch.object(chat_provider, "build_opener", side_effect=lambda *handlers: Inspect(handlers)), \
             patch.object(chat, "select_passages", side_effect=traced_lookup):
            if not args.legacy_offline:
                # Import after establishing the general question works. The trace reports 0 indexed here.
                indexed = []
                general = ask("Quelle est la capitale de la France ?", "auto", "general", 1)
                assert "paris" in general["content"].casefold() and not general["sources"]
            doc = owner.post(f"{path}/documents", files={"file": ("test_rag.txt", ORION.encode(), "text/plain")})
            assert doc.status_code == 201 and doc.json()["status"] == "indexed"
            did = doc.json()["id"]
            with chat_db() as conn:
                indexed = [r[0] for r in conn.execute(
                    "SELECT p.excerpt FROM passage p JOIN document d ON d.id=p.document_id "
                    "WHERE d.conversation_id=? AND d.id=?", (cid, did))]
            assert indexed == [ORION.replace("\n", " ")]
            assert other.post(f"{path}/messages", json={"question": PRICE}).status_code == 404
            print(json.dumps({"import_status": doc.status_code, "document": doc.json(),
                              "indexed_excerpts": indexed}, ensure_ascii=False))
            doc_answer = ask(PRICE, "auto", "document", 1)
            if args.legacy_offline:
                assert doc_answer["content"].startswith(DENIAL) and doc_answer["sources"][0]["document_id"] == did
                return
            for a in (doc_answer, ask(REFORMULATION, "auto", "document", 1)):
                assert re.search(r"\b70\s*(?:€|euros?\b)", a["content"], re.I)
                assert a["sources"] and "[1]" in a["content"]
                assert a["sources"][0]["document_id"] == did and a["sources"][0]["excerpt"] == indexed[0]
                assert not a["content"].startswith(("Je ne peux pas confirmer", "Passages retrouvés"))
            a = ask("Pourquoi le ciel est-il bleu ?", "auto", "general", 1)
            assert not a["sources"] and "70" not in a["content"]
            if args.live_gemini_authorized:
                assert re.search(r"diffus|rayleigh", a["content"], re.I)
            a = ask(ABSENT, "auto", "document", 0)
            assert not a["sources"] and "je ne trouve pas" in a["content"].lower()
            if not args.live_gemini_authorized:
                assert ask("Ma moyenne ?", "student", "student", 0)["sources"] == []
                assert ask(PRICE, "hybrid", "hybrid", 0)["sources"][0]["document_id"] == did
                with patch.dict(os.environ, {"CHAT_ALLOW_REMOTE_DOCUMENTS": "0"}):
                    a = ask(PRICE, "document", "document", 0)
                    assert "70 euros" in a["content"] and a["sources"][0]["document_id"] == did
            assert Counter(call["http"] for call in calls) == {200: 4}
            if not args.live_gemini_authorized:
                mock_denial = True
                a = ask(PRICE, "document", "document", 1)
                assert DENIAL not in a["content"] and "70 euros" in a["content"]
                assert a["sources"][0]["document_id"] == did
    finally:
        owner.close()
        other.close()
        app.dependency_overrides.pop(get_db, None)
        engine.dispose()


if __name__ == "__main__":
    main()

