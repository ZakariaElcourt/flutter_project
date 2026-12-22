from io import BytesIO

from pypdf import PdfWriter
from pypdf.generic import DecodedStreamObject, DictionaryObject, NameObject
from tests.test_study_sessions import client, _create_module
from app.api import revision
from app.core.security import create_access_token
from app.database.connection import get_db
from app.main import app
from app.models import User


def course():
    writer = PdfWriter()
    page = writer.add_blank_page(500, 500)
    font = DictionaryObject({NameObject("/Type"): NameObject("/Font"),
                             NameObject("/Subtype"): NameObject("/Type1"),
                             NameObject("/BaseFont"): NameObject("/Helvetica")})
    page[NameObject("/Resources")] = DictionaryObject({
        NameObject("/Font"): DictionaryObject({NameObject("/F1"): font})})
    stream = DecodedStreamObject()
    stream.set_data(b"BT /F1 10 Tf 10 450 Td (La regression permet de predire une valeur continue. "
                    b"La classification distingue plusieurs groupes.) Tj ET")
    page[NameObject("/Contents")] = writer._add_object(stream)
    data = BytesIO()
    writer.write(data)
    return data.getvalue()


def test_revision_flow(client, monkeypatch):
    key = _create_module(client, "ML")
    today = "2026-05-10"
    url = "/revision?today=" + today
    sem = client.post("/revision/semesters", json=dict(
        title="S2", start=today, end="2026-06-30")).json()["id"]
    exam = dict(title="Final", module_id=key, semester_id=sem, day="2026-07-01")
    assert client.post("/revision/exams", json=exam).status_code == 422
    exam["day"] = "2026-05-11"
    exam_id = client.post("/revision/exams", json=exam).json()["id"]
    exam["title"] = "Final ML"
    client.put(f"/revision/exams/{exam_id}", json=exam).raise_for_status()
    assert client.put(f"/revision/semesters/{sem}", json=dict(
        title="S2", start=today, end=today)).status_code == 409
    assert len(client.get(url).json()["plan"]) == 4
    assert client.delete(f"/revision/semesters/{sem}").status_code == 409
    for _ in range(2):
        client.post("/revision/focus", json=dict(module_id=key, day=today,
                    end_ms=1778364000000)).raise_for_status()
    assert len(client.get(url).json()["plan"]) == 3
    path = f"/revision/decks?module_id={key}"
    assert client.post(path, files={"file": ("fake.pdf", b"bad")}).status_code == 422
    deck = client.post(path, files={"file": ("ML.pdf", course())}).json()["id"]
    path = f"/revision/decks/{deck}"
    cards = client.get(path).json()
    assert len(cards) == 2 and cards[0]["page"] == 1
    for mode in ("quiz", "exam"):
        result = client.post(path + "/attempts", json=dict(
            answers=[c["answer"] for c in cards], day=today, mode=mode)).json()
        assert result == {"correct": 2, "total": 2}
    data = client.get(url).json()
    assert data["current"] == 25 and data["accuracy"] == 100
    assert data["attempts"] == 2
    assert client.get(f"/modules/{key}").json()["revision_counts"] == {
        "exams": 1, "decks": 1, "attempts": 2,
    }
    def fake(system, question, history):
        assert "ML.pdf" not in question and "Final" not in question
        return "Bravo"
    monkeypatch.setattr(revision, "complete", fake)
    assert client.post("/revision/coach?today=" + today).json()["message"] == "Bravo"
    generator = app.dependency_overrides[get_db]()
    db = next(generator)
    try:
        other = User(email="second@example.test", hashed_password="unused", is_active=True)
        db.add(other)
        db.commit()
        client.headers["authorization"] = f"Bearer {create_access_token(other.id)}"
    finally:
        generator.close()
    assert client.get(path).status_code == 404
    assert client.delete(path).status_code == 404
    assert client.get(url).json()["history"] == []
    assert client.post("/revision/exams", json=exam).status_code == 404
    client.headers.pop("authorization")
    assert client.get(path).status_code == 401


def test_semantic_import_requires_permission_and_checks_citations(client, monkeypatch):
    import json
    from app.services import revision as service

    module = _create_module(client, "TEXT")
    path = f"/revision/decks?semantic=true&language=ar&module_id={module}"
    files = {"file": ("course.pdf", course())}
    monkeypatch.setenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "0")
    assert client.post(path, files=files).status_code == 403
    monkeypatch.setenv("CHAT_ALLOW_REMOTE_DOCUMENTS", "1")

    def response(system, question, history, *, json_mode):
        assert "in ar." in system and json_mode and "course.pdf" not in question
        card = dict(prompt="ما نوع التنبؤ؟", choices=["قيمة","لون","فئة"], answer="قيمة",
                    page=1, explanation="تقدير قيمة مستمرة", quote="La regression permet de predire")
        return json.dumps([dict(card, page=2), dict(card, quote="This text is invented"), card])

    monkeypatch.setattr(service, "complete", response)
    key = client.post(path, files=files).json()["id"]
    cards = client.get(f"/revision/decks/{key}").json()
    assert len(cards) == 1 and cards[0]["page"] == 1
    monkeypatch.setattr(service, "complete", lambda *a, **kw: "invalid")
    assert client.post(path, files=files).status_code == 422


def test_custom_timer_retry_and_spaced_review(client):
    module = _create_module(client, "SRS")
    day = "2026-05-10"
    payload = dict(module_id=module, day=day, minutes=40, end_ms=1778364000000)
    for _ in range(2):
        client.post("/revision/focus", json=payload).raise_for_status()
    assert client.get("/revision?today=" + day).json()["current"] == 40
    deck = client.post(f"/revision/decks?module_id={module}",
                       files={"file": ("ML.pdf", course())}).json()["id"]
    path = f"/revision/decks/{deck}"
    for today, remembered, due in [(day, True, "2026-05-12"), (day, True, "2026-05-12"),
                                   ("2026-05-12", True, "2026-05-16"),
                                   ("2026-05-16", False, "2026-05-17")]:
        result = client.post(path + "/review", json=dict(index=0, day=today, remembered=remembered))
        assert result.json()["due"] == due
    assert "due" not in client.get(path).json()[1]
