import os
import sqlite3
from pathlib import Path


BASE_DIR = Path(__file__).resolve().parent.parent
SCHEMA_PATH = BASE_DIR / "schema.sql"


def get_db_path():
    """Get the SQLite database location from environment settings."""
    default_path = BASE_DIR / "data" / "wiremit.db"
    return Path(os.getenv("DB_PATH", str(default_path)))


def get_connection(db_path=None):
    """Create a database connection with foreign keys enabled."""
    path = Path(db_path) if db_path else get_db_path()

    # Ensure the database directory exists.
    path.parent.mkdir(parents=True, exist_ok=True)

    connection = sqlite3.connect(str(path))
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA foreign_keys = ON")

    return connection


def init_db(db_path=None):
    """Create database tables and insert sample data."""
    connection = get_connection(db_path)

    try:
        schema = SCHEMA_PATH.read_text(encoding="utf-8")
        connection.executescript(schema)
        connection.commit()
    finally:
        connection.close()