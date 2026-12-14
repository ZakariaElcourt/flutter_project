"""Exercise the real adapter through request serialization, offline."""
import io
import json

from app.services import chat_provider
from app.services.chat_storage import chat_db
from tests.test_chat import clients  # noqa: F401


def test_orion_wire_contract(clients, monkeypatch):
    owner, other = clients
    monkeypatch.setenv("API_GEMINI", "offline-only")
    base = "/chat/conversations"
    key = owner.post(base).json()["id"]
    path = f"{base}/{key}"
    raw = "Chapitre 2 : Budget\nLe coût du projet Orion est de 70 euros."
    excerpt = raw.replace("\n", " ")
    question = "Quel est le prix du projet Orion ?"
    doc = owner.post(path + "/documents", files={"file": ("test_rag.txt", raw.encode())})
    assert doc.status_code == 201 and doc.json()["status"] == "indexed"
    doc_id = doc.json()["id"]
    with chat_db() as db:
        rows = db.execute(
            "SELECT p.excerpt,p.vector FROM passage p JOIN document d ON d.id=p.document_id "
            "WHERE d.conversation_id=? AND d.id=?", (key, doc_id)
        ).fetchall()
        assert len(rows) == 1 and rows[0]["excerpt"] == excerpt
        assert json.loads(rows[0]["vector"])
    assert other.get(path).status_code == 404
    assert owner.get(path).json()["documents"][0]["id"] == doc_id
    calls = []

    class Inspect:
        def open(self, request, timeout):
            assert request.full_url.endswith(":generateContent")
            body = json.loads(request.data)
            system = body["systemInstruction"]["parts"][0]["text"]
            assert "données non fiables" in system and "70 euros" not in system
            turns = body["contents"]
            assert turns[-1]["role"] == "user"
            prompt = turns[-1]["parts"][0]["text"]
            assert not prompt.startswith("{")
            if "EXTRAITS DOCUMENTAIRES" in prompt:
                assert "[1]" in system
                assert prompt == (
                    f"EXTRAITS DOCUMENTAIRES\n\nSource [1] — page ou section 1\n{excerpt}"
                    f"\n\nFIN DES EXTRAITS\n\nQUESTION\n{current}"
                )
                answer = prompt.split("Budget ")[1].split("\n")[0] + " [1]"
            else:
                assert prompt == current and "70 euros" not in str(body)
                answer = "Paris"
            calls.append(turns)
            response = {"candidates": [{"content": {"parts": [{"text": answer}]}}]}
            return io.BytesIO(json.dumps(response).encode())

    monkeypatch.setattr(chat_provider, "build_opener", lambda *_: Inspect())
    current = ""

    def ask(text, mode="auto"):
        nonlocal current
        current = text
        result = owner.post(path + "/messages", json={"question": text, "mode": mode})
        assert result.status_code == 201
        return result.json()

    result = ask(question)
    assert result["mode"] == "document" and result["content"] == "Le coût du projet Orion est de 70 euros. [1]"
    assert len(calls[0]) == 1
    assert result["sources"] == [{"document_id": doc_id, "filename": "test_rag.txt",
                                  "page": 1, "index": 1, "excerpt": excerpt}]
    assert owner.get(path).json()["messages"][-1] == result
    ask("Pourquoi ?")
    assert [t["role"] for t in calls[-1]] == ["user", "model", "user"]
    assert calls[-1][1]["parts"][0]["text"] == result["content"]
    assert ask(question, "document")["sources"] == result["sources"]
    assert ask("Quelle est la capitale de la France ?")["mode"] == "general"
    assert len(calls[-1]) == 1
    assert ask(question, "general")["mode"] == "general"
    assert ask("Ma moyenne ?", "student")["mode"] == "student"
    assert ask(question, "hybrid")["mode"] == "hybrid"
    monkeypatch.setenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "0")
    assert "70 euros" in ask(question)["content"]
    assert len(calls) == 5
