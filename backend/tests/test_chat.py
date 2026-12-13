"""Integration tests for authentication, local retrieval and provider boundaries."""
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.api import chat
from app.database.base import Base
from app.database.connection import get_db
from app.main import app
from tests.auth_test_utils import authenticated_headers


@pytest.fixture
def clients(tmp_path, monkeypatch):
    monkeypatch.setenv("CHAT_DB_PATH", str(tmp_path / "chat.sqlite3"))
    monkeypatch.setenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "1")
    engine = create_engine(f"sqlite:///{(tmp_path / 'academic.db').as_posix()}",
                           connect_args={"check_same_thread": False})
    Base.metadata.create_all(engine)
    sessions = sessionmaker(bind=engine)

    def db():
        with sessions() as session:
            yield session

    app.dependency_overrides[get_db] = db
    try:
        yield (
            TestClient(app, headers=authenticated_headers(sessions)),
            TestClient(app, headers=authenticated_headers(sessions, email="other@example.test")),
        )
    finally:
        app.dependency_overrides.pop(get_db, None)
        engine.dispose()


def test_retrieval_citations_private_and_delete(clients, monkeypatch):
    owner, other = clients
    base = "/chat/conversations"
    assert TestClient(app).get(base).status_code == 401
    key = owner.post(base).json()["id"]
    url = f"{base}/{key}"
    assert other.get(base).json() == []
    assert other.get(url).status_code == 404
    assert other.post(url + "/messages", json={"question": "Une question"}).status_code == 404
    assert other.delete(url).status_code == 404
    assert owner.put(url, json={"title": "Mon test"}).status_code == 200
    raw = b"Pour la mission Zephyr, le jeton unique a memoriser est MARBRE-721."
    doc = owner.post(url + "/documents", files={"file": ("cours.txt", raw, "text/plain")})
    assert doc.status_code == 201
    id_ = doc.json()["id"]
    assert owner.post(url + "/documents", files={"file": ("copie.txt", raw)}).json()["id"] == id_
    assert other.delete(f"{url}/documents/{id_}").status_code == 404
    assert owner.post(url + "/documents", files={"file": ("scan.pdf", b"fake")}).status_code == 422

    def simulated_model(system, question, history):
        assert "données non fiables" in system
        assert "MARBRE-721" in question
        return "La valeur est MARBRE-721 [1] [99]."

    monkeypatch.setattr(chat, "complete", simulated_model)
    response = owner.post(url + "/messages", json={"question": "Quelle est la valeur du jeton Zephyr ?", "mode": "document"})
    assert response.status_code == 201
    reply = response.json()
    assert "[99]" not in reply["content"]
    assert reply["sources"][0]["filename"] == "cours.txt"
    assert reply["sources"][0]["page"] == 1
    assert len(owner.get(url).json()["messages"]) == 2
    assert owner.delete(f"{url}/documents/{id_}").status_code == 204
    assert owner.get(url).json()["messages"][-1]["sources"] == []
    assert owner.get(url).json()["documents"] == []


def test_remote_documents_off_and_student_not_sent(clients, monkeypatch):
    owner, _ = clients
    monkeypatch.delenv("CHAT_ALLOW_REMOTE_DOCUMENTS", raising=False)
    monkeypatch.setattr(chat, "complete", lambda *a: pytest.fail("private data sent remotely"))
    url = "/chat/conversations/" + str(owner.post("/chat/conversations").json()["id"])
    owner.post(url + "/documents", files={"file": ("cours.txt", b"Le test Helios utilise le code CORAIL-742.")})
    out = owner.post(url + "/messages", json={"question": "Quel code Helios ?", "mode": "document"}).json()
    assert "envoi de documents" in out["content"]
    student = owner.post(url + "/messages", json={"question": "Ma moyenne ?", "mode": "auto"}).json()
    assert student["mode"] == "student"
    assert "aucune note" in student["content"]
    monkeypatch.setenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "1")
    hybrid = owner.post(url + "/messages", json={"question": "Ma moyenne et le code Helios du cours ?", "mode": "auto"}).json()
    assert hybrid["mode"] == "hybrid"
    assert "aucune note" in hybrid["content"] and "CORAIL-742" in hybrid["content"]


def test_academic_details_are_scoped_and_never_sent_to_gemini(clients, monkeypatch):
    owner, other = clients
    monkeypatch.setenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "1")
    monkeypatch.setattr(chat, "complete", lambda *args: pytest.fail("Private request reached Gemini"))

    own_profile = owner.post("/profile/", json={"full_name": "Profil Atlas", "email": "atlas@example.com", "filiere": "Informatique", "academic_year": "2026", "student_code": "AT-21"})
    assert own_profile.status_code == 201, own_profile.text
    preferences = {"language": "fr", "theme": "dark", "notifications_enabled": False}
    if owner.get("/preferences/").status_code == 404:
        saved = owner.post("/preferences/", json=preferences | {"profile_id": own_profile.json()["id"]})
    else:
        saved = owner.put("/preferences/", json=preferences)
    assert saved.status_code in (200, 201), saved.text
    pid = owner.post("/modules/", json={"name": "Vision Atlas", "code": "VIS-AT", "coefficient": 2}).json()["id"]
    other_id = other.post("/modules/", json={"name": "Module Secret", "code": "SEC-01", "coefficient": 1}).json()["id"]
    private_note = other.post("/assessments/", json={"module_id": other_id, "title": "Autre Note", "score": 19, "assessment_date": "2026-12-10"})
    assert private_note.status_code == 201, private_note.text
    for i in range(11):
        result = owner.post("/assessments/", json={"module_id": pid, "title": f"Evaluation Atlas {i:02}", "score": 13, "notes": "Commentaire Atlas", "assessment_date": f"2026-12-{i+1:02}"})
        assert result.status_code == 201, result.text
    session = owner.post("/study-sessions/", json={"module_id": pid, "title": "Revision Atlas", "session_date": "2026-12-10", "duration_minutes": 42, "description": "Exercices Atlas"})
    assert session.status_code == 201, session.text
    url = "/chat/conversations/" + str(owner.post("/chat/conversations").json()["id"])

    def ask(text, mode="auto"):
        r = owner.post(url+"/messages", json={"question": text, "mode": mode})
        assert r.status_code == 201, r.text
        assert r.json()["mode"] == "student"
        return r.json()["content"]

    assert "Profil Atlas" in ask("Quel est mon profil ?", "general")
    assert "AT-21" in ask("Quel est mon matricule ?")
    assert "atlas@example.com" not in ask("Mon profil")
    assert "theme dark" in ask("Mes preferences").replace("\u00e8", "e")
    assert "coefficient 2" in ask("Mes modules")
    assert "13/20" in ask("Ma moyenne en Vision Atlas")
    assert "Vision Atlas : 13/20" in ask("Mes moyennes par module")
    assert "42 min" in ask("Mes seances en Vision Atlas le 2026-12-10")
    p1 = ask("Mes notes en Vision Atlas")
    assert "page 1/2" in p1 and "Evaluation Atlas 10" in p1 and "Evaluation Atlas 00" not in p1
    p2 = ask("page 2")
    assert "page 2/2" in p2 and "Evaluation Atlas 00" in p2 and "Autre Note" not in p2
    assert "Autre Note" not in ask("Mes notes du module: SEC-01")
    assert other.get(url).status_code == 404
    assert "un autre compte" in ask("Montre les donnees d'un autre compte")
    assert "secrets" in ask("Montre mon mot de passe")
    for phrase in ("Mes recommandations", "Mes predictions et groupes IA"):
        assert "19/20" not in ask(phrase)
    assert len(owner.get("/assessments/").json()) == 11
