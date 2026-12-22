"""Offline multi-document retrieval, actual FastAPI routes and REST envelope."""
import io
import json

import pytest

from app.services import chat_provider
from tests.test_chat import clients  # noqa: F401


DOCS = {
    "informatique.txt": "Le compilateur transforme le code source en code machine. "
                        "La compilation détecte certaines erreurs de syntaxe.",
    "reseaux.txt": "Chapitre 2 : Réseaux. Le serveur DNS associe un nom de domaine "
                   "à une adresse IP. Le cache DNS réduit la latence.",
    "ia.txt": "L’apprentissage automatique exploite les données pour produire un modèle. "
              "Le coût du modèle Atlas est de 32 euros.",
    "universite.txt": "Chapitre 4 : organisation du semestre. "
                      "La date limite de dépôt du mémoire est le 15 juin.",
}


@pytest.fixture
def corpus(clients, monkeypatch):
    owner, _ = clients
    cid = owner.post("/chat/conversations").json()["id"]
    path = f"/chat/conversations/{cid}"
    ids = {}
    for name, body in DOCS.items():
        response = owner.post(path + "/documents", files={"file": (name, body.encode("utf-8"), "text/plain")})
        assert response.status_code == 201 and response.json()["status"] == "indexed"
        ids[name] = response.json()["id"]

    monkeypatch.setenv("API_GEMINI", "test-corpus-no-network")
    monkeypatch.delenv("LLM_MAX_TOKENS", raising=False)
    calls = []

    class LocalTransport:
        def open(self, request, timeout):
            body = json.loads(request.data)
            calls.append(body)
            turns = body["contents"]
            assert turns[-1]["role"] == "user"
            assert body["generationConfig"]["maxOutputTokens"] == 1024
            system = body["systemInstruction"]["parts"][0]["text"]
            assert "Va droit à la réponse" in system and "si c’est utile" in system
            prompt = turns[-1]["parts"][0]["text"]
            if "EXTRAITS DOCUMENTAIRES" in prompt:
                excerpts = [name for name, txt in DOCS.items() if txt in prompt]
                assert len(excerpts) == 1, excerpts
                answer = DOCS[excerpts[0]] + " [1]"
            else:
                assert not any(txt in str(turns) for txt in DOCS.values())
                answer = "Réponse générale simulée."
            return io.BytesIO(json.dumps({"candidates":[{"finishReason":"STOP",
                              "content":{"parts":[{"text":answer}]}}]}).encode())

    monkeypatch.setattr(chat_provider, "build_opener", lambda *_: LocalTransport())

    def ask(question):
        response = owner.post(path + "/messages", json={"question": question, "mode": "auto"})
        assert response.status_code == 201
        return response.json()

    return ask, calls, ids


@pytest.mark.parametrize("question,filename", [
    ("Compilateur ?", "informatique.txt"),
    ("Comment fonctionne le compilateur ?", "informatique.txt"),
    ("À quoi sert le DNS ?", "reseaux.txt"),
    ("Quel est le prix du modèle Atlas ?", "ia.txt"),
    ("Combien coûte Atlas ?", "ia.txt"),
    ("Quelle est l’échéance du mémoire ?", "universite.txt"),
])
def test_corpus_question_retrieves_only_its_source(corpus, question, filename):
    ask, calls, ids = corpus
    result = ask(question)
    assert result["mode"] == "document"
    assert result["sources"] == [{"document_id": ids[filename], "filename": filename, "page": 1,
                                  "excerpt": DOCS[filename], "index": 1}]
    assert result["content"] == DOCS[filename] + " [1]"
    assert len(calls) == 1


def test_corpus_followup_general_and_absence(corpus):
    ask, calls, ids = corpus
    assert ask("DNS ?")["sources"][0]["document_id"] == ids["reseaux.txt"]
    follow = ask("Reformule ta réponse.")
    assert follow["mode"] == "document" and follow["sources"][0]["document_id"] == ids["reseaux.txt"]
    assert [row["role"] for row in calls[-1]["contents"]] == ["user", "model", "user"]

    sky = ask("Quel est le dénivelé du Kilimandjaro ?")
    assert sky["mode"] == "general" and not sky["sources"]
    assert calls[-1]["contents"] == [{"role": "user", "parts": [{"text": "Quel est le dénivelé du Kilimandjaro ?"}]}]

    count = len(calls)
    for q in ("Quel est le dénivelé du Kilimandjaro selon le document ?",
              "Qui est le fondateur d’Atlas selon le document ?"):
        result = ask(q)
        assert result["mode"] == "document" and not result["sources"]
        assert "ne trouve pas" in result["content"]
    assert len(calls) == count


def test_phrase_priority_and_grouped_citations():
    from app.services.chat_documents import select_passages
    from app.api.chat import _sources
    rows = [dict(excerpt=text, vector={}, page=i) for i, text in enumerate(
        ["réseau très profond neuronal", "réseau neuronal", "réseau neuronal"], 1)]
    assert [x["page"] for x in select_passages("réseau neuronal", rows)] == [2, 1]
    sources = [{"index": 1}, {"index": 2}]
    assert _sources("A [1, 2, 9]", sources) == ("A [1][2]", sources)


def test_pdf_citations_respect_requested_page():
    from app.services.chat_documents import select_passages
    rows = [dict(excerpt="réseau neuronal", page=i, vector={}) for i in [1, 2]]
    for question in ["réseau neuronal page 2", "réseau neuronal p. 2", "الصفحة ٢"]:
        assert select_passages(question, rows) == rows[1:]
    assert select_passages("page 3", rows, summary=True) == []
