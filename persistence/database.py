from __future__ import annotations
import sqlite3
from pathlib import Path
from .migrations import run_migrations
from result import Ok, Result, Err

PROJECT_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_ROOT / "data"
DATABASE_PATH = DATA_DIR / "simulation.db"

def get_connection() -> sqlite3.Connection:
    """Open a SQLite connection with foreign keys and named-column rows."""
    connection = sqlite3.connect(DATABASE_PATH)
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA foreign_keys = ON")
    connection.execute("PRAGMA busy_timeout = 5000;")
    return connection


def initialize_database() -> None:
    """Ensure the data directory and database file exist."""
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    with get_connection() as connection:
        # Write the SQLite header without creating application tables.
        connection.execute("PRAGMA user_version = 0")
        run_migrations(connection)
