"""Synthetic end-to-end routing and transport regressions. No real provider."""
import io
from urllib.error import HTTPError

import pytest

from app.api import chat
from app.services import chat_provider
from app.services.chat_documents import select_passages, vector
from tests.test_chat import clients  # noqa: F401


@pytest.fixture
def thread(clients, monkeypatch):
    owner, other = clients
    base = "/chat/conversations"
    path = f"{base}/{owner.post(base).json()['id']}"
    calls = []

    def fake(system, payload, history):
        calls.append((payload, history))
        return "Explication [1]" if "EXTRAITS DOCUMENTAIRES" in payload else "Explication générale"

    monkeypatch.setattr(chat, "complete", fake)

    def ask(q, mode="auto"):
        res = owner.post(path + "/messages", json={"question": q, "mode": mode})
        assert res.status_code == 201, res.text
        return res.json()

    def upload(text="Chapitre 2 : le coût du projet Orion est de 70 euros."):
        result = owner.post(path + "/documents", files={"file": ("cours.txt", text.encode())})
        assert result.status_code == 201

    return ask, upload, calls, path, other


def test_student_advice_tracks_pass_mark(clients, thread):
    owner, _ = clients
    ask, _, calls, _, _ = thread
    module = owner.post("/modules/", json={"name": "Dart", "code": "DA", "coefficient": 1})
    assert module.status_code == 201
    for day in (1, 2):
        grade = owner.post("/assessments/", json={
            "module_id": module.json()["id"], "title": "Quiz",
            "score": 11.99, "assessment_date": f"2026-05-0{day}",
        })
        assert grade.status_code == 201
    answer = ask("Mes recommandations", mode="student")
    assert "Renforcer les acquis" in answer["content"]
    url = f"/assessments/{grade.json()['id']}"
    assert owner.put(url, json={"score": 12.01}).status_code == 200
    assert "Renforcer les acquis" not in ask("Mes recommandations", mode="student")["content"]
    assert calls == []


def test_auto_changes_context(thread, monkeypatch):
    ask, upload, calls, path, other = thread
    assert ask("Bonjour")["mode"] == "general"
    assert ask("What is gravity?")["mode"] == "general"
    upload()
    assert ask("ما هي الجاذبية؟")["mode"] == "general"
    assert ask("Quel est le prix du projet Orion ?")["sources"]
    assert ask("Et le deuxième chapitre ?")["sources"]
    assert ask("Explique davantage.")["sources"]
    assert calls[-1][1][-1]["content"] == "Explication [1]"
    assert other.get(path).status_code == 404
    assert other.post(path + "/messages", json={"question": "Pourquoi ?"}).status_code == 404
    monkeypatch.setenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "0")
    n = len(calls)
    assert "70 euros" in ask("Pourquoi ?")["content"]
    assert ask("ما هو معدلي؟")["mode"] == "student"
    assert ask("Et ma moyenne et le prix du projet Orion du cours ?")["mode"] == "hybrid"
    assert len(calls) == n
    assert ask("Explain recursion")["mode"] == "general"
    assert calls[-1] == ("Explain recursion", [])


def test_strict_absence_and_explicit_modes(thread):
    ask, upload, calls, *_ = thread
    assert "Aucun document" in ask("Résume le document")["content"]
    upload()
    for q in ("Quelle est la capitale du Japon dans le document ?", "Selon le PDF, qui est Mozart ?"):
        result = ask(q)
        assert not result["sources"] and "ne trouve pas" in result["content"]
    assert ask("Bonjour", "document")["mode"] == "document"
    assert ask("Bonjour", "student")["mode"] == "student"
    assert ask("Prix Orion", "hybrid")["mode"] == "hybrid"
    assert not calls
    assert ask("Prix Orion", "general")["mode"] == "general"
    assert calls[-1][0] == "Prix Orion"


def test_orion_paraphrase_and_missing_founder_use_correct_modes(thread):
    ask, upload, calls, *_ = thread
    upload()
    for question in ("Quel est le prix du projet Orion ?", "Combien coûte Orion ?"):
        result = ask(question)
        assert result["mode"] == "document"
        assert [s["index"] for s in result["sources"]] == [1]
        assert result["sources"][0]["filename"] == "cours.txt"
        assert "le coût du projet Orion est de 70 euros." in calls[-1][0]
        assert calls[-1][0].endswith(f"QUESTION\n{question}")

    general = ask("Pourquoi le ciel est-il bleu ?")
    assert general["mode"] == "general" and not general["sources"]
    assert calls[-1] == ("Pourquoi le ciel est-il bleu ?", [])
    before = len(calls)
    absent = ask("Qui est le fondateur d'Orion selon le document ?")
    assert absent["mode"] == "document" and not absent["sources"]
    assert "ne trouve pas" in absent["content"] and len(calls) == before


def test_orion_founder_keeps_evidence_with_an_explicit_founder(thread):
    ask, upload, calls, *_ = thread
    upload("Le projet Orion coûte 70 euros.")
    upload("Le projet Orion a été fondé par Camille Exemple.")
    result = ask("Qui est le fondateur d'Orion selon le document ?")
    assert result["mode"] == "document"
    assert len(result["sources"]) == 1 and "Camille Exemple" in result["sources"][0]["excerpt"]
    assert "70 euros" not in calls[-1][0]


def test_followups_and_summary(thread):
    ask, upload, calls, *_ = thread
    ask("Explique la récursivité.")
    for q in ("Explique davantage.", "Donne-moi un exemple.", "Résume ça.", "Pourquoi ?",
              "Traduis ta réponse.", "Simplifie ton explication."):
        assert ask(q)["mode"] == "general"
        assert calls[-1][1][-1]["content"] == "Explication générale"
    upload("DEBUT " + "valeur " * 3000 + "FINALE")
    ask("Résume le document importé.")
    prompt = calls[-1][0]
    samples = prompt.split("Source [")[1:]
    assert len(samples) == 12 and "échantillon partiel" in prompt
    assert "DEBUT" in samples[0] and "FINALE" in samples[-1]


@pytest.mark.parametrize("query,expected", [
    ("Quel est le prix du projet Orion ?", [0]), ("How much is the cost?", [0]),
    ("ما هو السعر؟", [0]), ("CPU ?", [2]), ("Et le deuxième chapitre ?", [1]),
    ("Quelle est la capitale du Japon dans le document ?", []), ("Bonjour", []),
    ("Quelle est la date limite ?", [3]),
])
def test_lookup(query, expected):
    docs = ["Le coût du projet Orion est de 70 euros.", "Chapitre 2 : la photosynthèse transforme la lumière.",
            "Le CPU effectue des calculs.", "La date limite du devoir est lundi."]
    rows = [dict(excerpt=t, vector=vector(t)) for t in docs]
    assert [docs.index(r["excerpt"]) for r in select_passages(query, rows)] == expected


@pytest.mark.parametrize("code,fragment", [
    (400, "rejeté"), (401, "authentification"), (403, "refusé"), (404, "introuvable"),
    (429, "quota"), (503, "indisponible"), (0, "Délai"), (200, "texte"),
])
def test_transport(monkeypatch, code, fragment):
    monkeypatch.setenv("API_GEMINI", "dummy-test")
    monkeypatch.setenv("LLM_TIMEOUT", "45")

    class Stub:
        def open(self, req, timeout):
            assert timeout == 45
            if not code:
                raise TimeoutError()
            if code == 200:
                return io.BytesIO(b'{"candidates":[{"content":{"parts":[]}}]}')
            raise HTTPError(req.full_url, code, "dummy-test", {}, None)

    monkeypatch.setattr(chat_provider, "build_opener", lambda *_: Stub())
    with pytest.raises(chat.ChatUnavailable) as error:
        chat_provider.complete("system", "hello", [])
    assert error.value.status == (429 if code == 429 else 503)
    assert fragment in str(error.value) and "dummy-test" not in str(error.value)


def test_quota_preserves_evidence(thread, monkeypatch):
    ask, upload, *_ = thread
    upload()

    def fail(*args):
        raise chat.ChatUnavailable("quota Gemini", 429)

    monkeypatch.setattr(chat, "complete", fail)
    result = ask("Prix du projet Orion ?")
    assert "quota Gemini" in result["content"] and result["sources"]


def test_general_after_upload_and_private_followup(thread):
    ask, upload, calls, *_ = thread
    upload()
    assert ask("Explique-moi la régression")["mode"] == "general"
    assert ask("My study time?")["mode"] == "student"
    assert ask("Pourquoi ?")["mode"] == "student"
    assert len(calls) == 1
    assert not ask("What is in chapter 3?")["sources"]
    assert len(calls) == 1


def test_summary_covers_short_attachment():
    rows = [{"document_id": 1, "excerpt": str(i)} for i in range(30)]
    rows.insert(2, {"document_id": 2, "excerpt": "short"})
    samples = select_passages("Résumé", rows, summary=True)
    assert len(samples) == 12
    assert {"short", "0", "29"} <= {r["excerpt"] for r in samples}


def test_no_generated_claim_without_valid_citation(thread, monkeypatch):
    ask, upload, *_ = thread
    upload()
    monkeypatch.setattr(chat, "complete", lambda *_: "Imaginaire [99]")
    result = ask("Prix Orion", "document")
    assert "Imaginaire" not in result["content"]
    assert "70 euros" in result["content"]
