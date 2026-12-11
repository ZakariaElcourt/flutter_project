"""Private persistence; no changes to the dashboard's academic database."""
from contextlib import contextmanager, closing
import os
from pathlib import Path
import sqlite3

from app.core.config import settings


@contextmanager
def chat_db():
    default_path = settings.database_path.with_name(settings.database_path.stem + ".chat.sqlite3")
    path = Path(os.getenv("CHAT_DB_PATH", str(default_path))).resolve()
    if path == settings.database_path.resolve() or path.is_relative_to(settings.uploads_dir.resolve()):
        raise RuntimeError("Chat storage must be separate and private.")
    path.parent.mkdir(parents=True, exist_ok=True)
    with closing(sqlite3.connect(path, timeout=5)) as conn, conn:
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA foreign_keys=ON")
        conn.executescript("""
        CREATE TABLE IF NOT EXISTS conversation (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner TEXT NOT NULL, title TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS idx_conversation_owner ON conversation(owner, id);
        CREATE TABLE IF NOT EXISTS message (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            conversation_id INTEGER NOT NULL REFERENCES conversation(id) ON DELETE CASCADE,
            role TEXT NOT NULL, content TEXT NOT NULL, mode TEXT NOT NULL, sources TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS idx_chat_messages ON message(conversation_id, id);
        CREATE TABLE IF NOT EXISTS document (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            conversation_id INTEGER NOT NULL REFERENCES conversation(id) ON DELETE CASCADE,
            filename TEXT NOT NULL, pages INTEGER NOT NULL, digest TEXT NOT NULL,
            UNIQUE (conversation_id, digest)
        );
        CREATE TABLE IF NOT EXISTS passage (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            document_id INTEGER NOT NULL REFERENCES document(id) ON DELETE CASCADE,
            page INTEGER NOT NULL, excerpt TEXT NOT NULL, vector TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS idx_chat_passages ON passage(document_id, id);
        """)
        yield conn
