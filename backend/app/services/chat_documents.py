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


def select_passages(question: str, rows: list[dict], *, summary: bool = False) -> list[dict]:
    if summary:
        n = len(rows)
        count = min(n, 12)
        return [rows[i * (n - 1) // max(count - 1, 1)] for i in range(count)]
    query = vector(question)
    stop = {"what", "which", "where", "when", "with", "from", "please", "tell", "about",
            "dans", "quelle", "quel", "quels", "quelles", "pour", "peux", "consulter",
            "cours", "fichier", "document", "comment", "quand", "avec", "donne",
            "reponds", "donnees", "readme", "faut", "this", "that", "could", "under"}
    def terms(text):
        simple = unicodedata.normalize("NFKD", text.casefold())
        ascii_accents = "".join(c for c in simple if not unicodedata.combining(c))
        return set(re.findall(r"[^\W_]{4,}", ascii_accents)) - stop

    query_terms = terms(question)
    scores = []
    for i, row in enumerate(rows):
        saved = row["vector"]
        similarity = sum(query[k] * saved.get(k, 0) for k in query)
        overlap = query_terms & terms(row["excerpt"])
        exact_score = min(len(overlap), 3) * 0.11
        score = similarity + exact_score
        if score >= 0.13:
            scores.append((score, i))
    scores.sort(key=lambda pair: (-pair[0], pair[1]))
    return [rows[i] for _, i in scores[:4]]
