"""SQLite database helpers for the industrial simulation project."""

from __future__ import annotations

import sqlite3
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_ROOT / "data"
DATABASE_PATH = DATA_DIR / "simulation.db"


def get_connection() -> sqlite3.Connection:
    """Open a SQLite connection with foreign keys and named-column rows."""
    connection = sqlite3.connect(DATABASE_PATH)
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA foreign_keys = ON")
    return connection


def initialize_database() -> None:
    """Ensure the data directory and database file exist."""
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    with get_connection() as connection:
        # Write the SQLite header without creating application tables.
        connection.execute("PRAGMA user_version = 0")
