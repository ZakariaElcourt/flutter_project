"""Local document parsing and bounded retrieval for the study assistant."""
from hashlib import sha256
from io import BytesIO
from pathlib import PurePosixPath
import re
import unicodedata
from xml.etree import ElementTree
from zipfile import ZipFile

from sklearn.feature_extraction.text import HashingVectorizer

LIMIT = 5 * 1024 * 1024
MAX_SECTIONS = 100
MAX_CHUNKS = 180
_VECTOR = HashingVectorizer(
    analyzer="char_wb", ngram_range=(3, 5), n_features=2**17,
    alternate_sign=False, norm="l2", strip_accents="unicode",
)


def safe_filename(value: str) -> str:
    value = PurePosixPath(value.replace("\\", "/")).name
    return "".join(c for c in value if not unicodedata.category(c).startswith("C"))[-160:]


def _office(raw: bytes, suffix: str) -> list[str]:
    def parse(z: ZipFile, name: str):
        info = z.getinfo(name)
        if info.file_size > LIMIT:
            raise ValueError("Section du document trop volumineuse.")
        xml = z.read(info)
        if b"<!doctype" in xml.replace(b"\x00", b"").lower() or b"<!entity" in xml.replace(b"\x00", b"").lower():
            raise ValueError("Structure de document non prise en charge.")
        return ElementTree.fromstring(xml)

    def texts(node, names):
        return [t.text for t in node.iter() if t.tag.rsplit("}", 1)[-1] in names and t.text]

    with ZipFile(BytesIO(raw)) as z:
        entries = z.infolist()
        if len(entries) > 3500 or sum(x.file_size for x in entries) > 30 * 1024 * 1024:
            raise ValueError("Document compressé trop volumineux.")
        names = set(z.namelist())
        if suffix == ".docx":
            root = parse(z, "word/document.xml")
            paragraphs = [" ".join(texts(x, {"t"})) for x in root.iter() if x.tag.rsplit("}", 1)[-1] == "p"]
            return ["\n".join(paragraphs)]
        pattern = r"ppt/slides/slide(\d+)\.xml" if suffix == ".pptx" else r"xl/worksheets/sheet(\d+)\.xml"
        indexed = sorted((int(m[1]), name) for name in names if (m := re.fullmatch(pattern, name)))
        if len(indexed) > MAX_SECTIONS:
            raise ValueError("Document trop long.")
        if suffix == ".pptx":
            return ["\n".join(texts(parse(z, name), {"t"})) for _, name in indexed]
        shared = []
        if "xl/sharedStrings.xml" in names:
            shared = [" ".join(texts(x, {"t"})) for x in parse(z, "xl/sharedStrings.xml") if x.tag.rsplit("}", 1)[-1] == "si"]
        sheets = []
        for _, name in indexed:
            lines = []
            for row in parse(z, name).iter():
                if row.tag.rsplit("}", 1)[-1] != "row":
                    continue
                vals = []
                for cell in row:
                    value = " ".join(texts(cell, {"v", "t"}))
                    if cell.get("t") == "s" and value.isdecimal() and int(value) < len(shared):
                        value = shared[int(value)]
                    vals.append(value)
                lines.append(" | ".join(vals))
            sheets.append("\n".join(lines))
        return sheets


def extract(raw: bytes, name: str) -> tuple[str, int, list[tuple[int, str]]]:
    if not raw or len(raw) > LIMIT:
        raise ValueError("Choisis un fichier non vide de 5 Mo maximum.")
    suffix = PurePosixPath(name).suffix.lower()
    try:
        if suffix == ".pdf":
            if not raw.startswith(b"%PDF-"):
                raise ValueError("Ce fichier n’est pas un PDF valide.")
            from pypdf import PdfReader

            reader = PdfReader(BytesIO(raw))
            if reader.is_encrypted or len(reader.pages) > MAX_SECTIONS:
                raise ValueError("PDF protégé ou de plus de 100 pages.")
            pages = []
            for page in reader.pages:
                contents = page.get_contents()
                if contents is not None and len(contents.get_data()) > LIMIT:
                    raise ValueError("Page PDF trop volumineuse.")
                pages.append(page.extract_text() or "")
        elif suffix in {".docx", ".pptx", ".xlsx"}:
            pages = _office(raw, suffix)
        elif suffix in {".txt", ".csv"}:
            source = raw.decode("utf-8-sig")
            if "\x00" in source:
                raise ValueError("Le document doit contenir du texte UTF-8.")
            pages = [source]
        else:
            raise ValueError("Formats acceptés : PDF, DOCX, TXT, CSV, XLSX, PPTX.")
    except ImportError:
        raise
    except (ValueError, UnicodeError):
        raise
    except Exception as exc:
        raise ValueError("Impossible de lire ce document.") from exc
    chunks = []
    for page, source in enumerate(pages, 1):
        words = source.split()
        for at in range(0, len(words), 145):
            chunk = " ".join(words[at:at + 180])[:3200]
            if not chunk:
                continue
            # Deduplicate the trailing overlap when the last passage already covers it.
            if at and len(words) - at <= 35:
                break
            chunks.append((page, chunk))
            if len(chunks) > MAX_CHUNKS:
                raise ValueError("Le document contient trop de texte pour la limite de démonstration.")
    if not chunks:
        raise ValueError("Aucun texte lisible. Pour un PDF scanné, utilise un PDF avec du texte ou un OCR.")
    return sha256(raw).hexdigest(), len(pages), chunks


def vector(text: str) -> dict[str, float]:
    row = _VECTOR.transform([text])
    return {str(i): round(float(v), 6) for i, v in zip(row.indices, row.data)}


# Keep persisted vectors compatible. Canonical terms supplement character similarity.
_STOP = set("""
le les des qu il elle on peut faire savoir sujet propos information informations une un du de la et en sur au aux que est qui se ou ce ces cet cette ca cela
quelle quel quelles quels combien pour dans selon dit parle trouve indique contient concerne fait
donne moi dis peux vous expliquer explique detaille comment quand pourquoi avec plus par
cours fichier joint importe document documents texte pdf extrait support page passage
what which where when why how much does is are about of to in on and the an this that
please tell me from with file uploaded attached according say says explain chapter
ما هو هي في من عن على هل الى اشرح حسب هذا هذه ما هو ماذا يقول الملف المستند الوثيقة
chapitre section الفصل chapitre resume resumer summarize summary لخص
""".split())
_GROUPS = (
    "cout couts coute coutent couter prix tarif cost price تكلفة التكلفة السعر سعر",
    "fondateur fondateurs fondatrice fondatrices fonde fondee fondes fondees founder founders founded",
    "deadline echeance delai الموعد الاجل",
    "but objectif objectifs goal goals purpose aim هدف الهدف الاهداف",
    "methode method approach approche الطريقة المنهج",
    "risque risques risk risks المخاطر",
    "apprentissage learning التعلم",
    "machine automatique الالي",
    "intelligence الذكاء", "artificielle artificial الاصطناعي",
    "reseau reseaux network networks الشبكة الشبكات",
    "neural neurones neuronaux العصبية",
    "definition meaning signification تعريف",
    "examen exam الامتحان",
    "date تاريخ التاريخ",
    "projet project المشروع",
)
_ALIAS = {term: group.split()[0] for group in _GROUPS for term in group.split()}


def terms(text: str) -> set[str]:
    simple = "".join(c for c in unicodedata.normalize("NFKD", text.casefold())
                     if not unicodedata.combining(c))
    # Strip generic French question frames without weakening subject matching.
    simple = re.sub(
        r"^\s*(?:comment\s+(?:fonctionne(?:nt)?|marche(?:nt)?)|"
        r"a\s+quoi\s+ser(?:t|vent)|c.est\s+quoi)\b[\s:,-]*", "", simple,
    )
    simple = re.sub(r"\bdate limite\b", "deadline", simple)
    simple = re.sub(r"\b(?:chapitre|chapter|الفصل)\s+(\d+)\b", r"chap\1", simple)
    simple = re.sub(r"\b(?:deuxieme chapitre|second chapter|الفصل الثاني)\b", "chap2", simple)
    simple = re.sub(r"\b(?:premier chapitre|first chapter|الفصل الاول)\b", "chap1", simple)
    simple = re.sub(r"\b(deuxieme|second|الثاني)\b", "2", simple)
    simple = re.sub(r"\b(premier|first|الاول)\b", "1", simple)
    return {_ALIAS.get(t, t) for t in re.findall(r"[^\W_]+", simple)
            if (len(t) >= 2 or t.isdecimal()) and t not in _STOP}


def _spread(rows, count):
    return [rows[i * (len(rows) - 1) // max(count - 1, 1)] for i in range(count)]


def select_passages(question: str, rows: list[dict], *, summary: bool = False) -> list[dict]:
    # Never cite another page when a student explicitly names a PDF page.
    page = re.search(r"\b(?:page|p\.|الصفحة|صفحة)\s*(\d+)\b", question, re.I)
    if page:
        rows = [row for row in rows if row.get("page") == int(page[1])]
        question = question[:page.start()] + " " + question[page.end():]
        if not terms(question):
            summary = True
    if summary:
        groups = {}
        for row in rows:
            groups.setdefault(row.get("document_id"), []).append(row)
        # Allocate one slot per file before distributing spare slots by length.
        sizes = {key: 1 for key in groups}
        for _ in range(min(len(rows), 12) - len(groups)):
            key = max(groups, key=lambda k: len(groups[k]) / sizes[k])
            sizes[key] += 1
        return [r for k, group in groups.items() for r in _spread(group, sizes[k])]
    wanted = terms(question)
    if not wanted:
        return []
    query = vector(question)
    required = {t for t in wanted if re.fullmatch(r"chap[0-9]+", t)}
    # A project name alone is not evidence of its founder.
    required |= wanted & {"fondateur"}
    words = re.findall(r"\w+", question.casefold())
    phrases = {f"{a} {b}" for a, b in zip(words, words[1:]) if terms(a) and terms(b)}
    scores = []
    for i, row in enumerate(rows):
        overlap = wanted & terms(row["excerpt"])
        if not overlap or not required <= overlap or len(overlap) * 2 < len(wanted):
            continue
        saved = row["vector"]
        similarity = sum(v * saved.get(k, 0) for k, v in query.items())
        # Prefer adjacent query words to scattered matches, then vector similarity.
        normalized = " ".join(re.findall(r"\w+", row["excerpt"].casefold()))
        pairs = sum(phrase in normalized for phrase in phrases)
        scores.append((len(overlap), pairs, similarity, i))
    scores.sort(key=lambda x: (-x[0], -x[1], -x[2], x[3]))
    selected, seen = [], set()
    for hits, _, _, i in scores:
        if hits != scores[0][0] or len(selected) == 4:
            break
        row = rows[i]
        key = (row.get("document_id"), " ".join(row["excerpt"].casefold().split()))
        if key not in seen:
            seen.add(key)
            selected.append(row)
    return selected
