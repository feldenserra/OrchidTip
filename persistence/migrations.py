import sqlite3
from dataclasses import dataclass
from typing import Callable

@dataclass(frozen=True)
class Migration:
    version: int
    name: str
    apply: Callable[[sqlite3.Connection], None]

def migration_001_init(conn: sqlite3.Connection) -> None:
    conn.executescript("""
        CREATE TABLE IF NOT EXISTS simulations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            env_version TEXT NOT NULL DEFAULT '1.0',
            config_json TEXT NOT NULL DEFAULT '{}',
            created_at TEXT NOT NULL DEFAULT (datetime('now'))
        );

        CREATE TABLE IF NOT EXISTS simulation_runs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            simulation_id INTEGER NOT NULL REFERENCES simulations(id) ON DELETE CASCADE,
            seed INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending'
                CHECK (status IN ('pending', 'running', 'completed', 'failed')),
            params_json TEXT NOT NULL DEFAULT '{}',
            started_at TEXT,
            completed_at TEXT,
            created_at TEXT NOT NULL DEFAULT (datetime('now'))
        );

        CREATE TABLE IF NOT EXISTS simulation_run_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            run_id INTEGER NOT NULL REFERENCES simulation_runs(id) ON DELETE CASCADE,
            seq INTEGER NOT NULL,
            tick INTEGER NOT NULL DEFAULT 0,
            event_type TEXT NOT NULL,
            actor_id TEXT,
            payload_json TEXT NOT NULL DEFAULT '{}',
            occurred_at TEXT NOT NULL DEFAULT (datetime('now')),
            UNIQUE (run_id, seq)
        );

        CREATE INDEX IF NOT EXISTS idx_runs_simulation_id
            ON simulation_runs(simulation_id);

        CREATE INDEX IF NOT EXISTS idx_run_items_run_tick
            ON simulation_run_items(run_id, tick, seq);
    """)

MIGRATIONS: list[Migration] = [
    Migration(1, "init_tables", migration_001_init),
]

def run_migrations(conn: sqlite3.Connection, migrations: list[Migration] = MIGRATIONS) -> None:
    conn.execute("""
        CREATE TABLE IF NOT EXISTS schema_migrations (
            version INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            applied_at TEXT NOT NULL DEFAULT (datetime('now'))
        );
    """)
    conn.commit()

    applied = {
        row["version"]
        for row in conn.execute("SELECT version FROM schema_migrations")
    }

    for migration in sorted(migrations, key=lambda m: m.version):
        if migration.version in applied:
            print('DB ~ No Migrations to Apply')
            continue

        # DDL in SQLite can behave subtly with implicit commits; wrap carefully
        try:
            conn.execute("BEGIN;")
            migration.apply(conn)
            print('DB ~ Applying Migration (?):(?)', migration.version, migration.name)
            conn.execute(
                "INSERT INTO schema_migrations (version, name) VALUES (?, ?);",
                (migration.version, migration.name),
            )
            conn.commit()
        except Exception:
            conn.rollback()
            raise