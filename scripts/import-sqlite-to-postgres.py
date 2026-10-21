#!/usr/bin/env python3
"""Import FAQFlow records from the legacy SQLite database into PostgreSQL."""

import argparse
import os
import shutil
import sqlite3
import subprocess
import sys
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlsplit


TABLES = [
    ("Session", {"isOnline", "accountOwner", "collaborator", "emailVerified"}),
    ("Category", set()),
    ("Group", set()),
    ("FAQ", set()),
    ("FaqGroup", set()),
    ("FaqProduct", set()),
    ("FaqCollection", set()),
    ("FaqAnalyticsEvent", set()),
]


def sql_value(value, boolean=False):
    if value is None:
        return "NULL"
    if boolean:
        return "TRUE" if value else "FALSE"
    if isinstance(value, bool):
        return "TRUE" if value else "FALSE"
    if isinstance(value, (int, float)):
        return str(value)
    return "'" + str(value).replace("'", "''") + "'"


def postgres_environment(database_url):
    parsed = urlsplit(database_url)
    if parsed.scheme not in {"postgres", "postgresql"} or not parsed.path.strip("/"):
        raise ValueError("DATABASE_URL must be a PostgreSQL connection URL")

    environment = os.environ.copy()
    connection = {
        "PGHOST": unquote(parsed.hostname or ""),
        "PGPORT": str(parsed.port or 5432),
        "PGDATABASE": unquote(parsed.path.lstrip("/")),
        "PGUSER": unquote(parsed.username or ""),
        "PGPASSWORD": unquote(parsed.password or ""),
        "PGAPPNAME": "faqflow-sqlite-import",
    }
    for name, value in connection.items():
        if value:
            environment[name] = value

    query = parse_qs(parsed.query)
    for parameter, variable in (
        ("sslmode", "PGSSLMODE"),
        ("sslrootcert", "PGSSLROOTCERT"),
        ("sslcert", "PGSSLCERT"),
        ("sslkey", "PGSSLKEY"),
        ("connect_timeout", "PGCONNECT_TIMEOUT"),
    ):
        if parameter in query:
            environment[variable] = query[parameter][0]
    return environment


def read_sqlite_rows(database_path):
    if not database_path.is_file():
        raise FileNotFoundError(f"SQLite database not found: {database_path}")

    connection = sqlite3.connect(f"file:{database_path}?mode=ro", uri=True)
    try:
        available = {
            row[0]
            for row in connection.execute(
                "SELECT name FROM sqlite_master WHERE type = 'table'"
            )
        }
        table_rows = []
        for table, boolean_columns in TABLES:
            if table not in available:
                raise ValueError(f"Expected SQLite table is missing: {table}")
            columns = [
                row[1]
                for row in connection.execute(f'PRAGMA table_info("{table}")')
            ]
            rows = connection.execute(f'SELECT * FROM "{table}"').fetchall()
            table_rows.append((table, columns, boolean_columns, rows))
        return table_rows
    finally:
        connection.close()


def build_import_sql(table_rows):
    statements = [
        "BEGIN;",
        "DO $$ BEGIN",
        "IF "
        + " OR ".join(
            f'EXISTS (SELECT 1 FROM "{table}" LIMIT 1)'
            for table, _, _, _ in table_rows
        )
        + " THEN",
        "RAISE EXCEPTION 'Import target must have empty FAQFlow application tables';",
        "END IF;",
        "END $$;",
    ]

    for table, columns, boolean_columns, rows in table_rows:
        if not rows:
            continue
        quoted_columns = ", ".join(f'"{column}"' for column in columns)
        for row in rows:
            values = ", ".join(
                sql_value(value, column in boolean_columns)
                for column, value in zip(columns, row)
            )
            statements.append(
                f'INSERT INTO "{table}" ({quoted_columns}) VALUES ({values});'
            )

    statements.append("COMMIT;")
    return "\n".join(statements) + "\n"


def main():
    parser = argparse.ArgumentParser(
        description="Import the legacy SQLite records into an initialized PostgreSQL database."
    )
    parser.add_argument(
        "--sqlite",
        type=Path,
        default=Path("prisma/dev.sqlite"),
        help="Path to the source SQLite database (default: prisma/dev.sqlite)",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Report source row counts without connecting to PostgreSQL.",
    )
    args = parser.parse_args()

    table_rows = read_sqlite_rows(args.sqlite)
    counts = [(table, len(rows)) for table, _, _, rows in table_rows]
    print("SQLite source row counts:")
    for table, count in counts:
        print(f"  {table}: {count}")
    if args.dry_run:
        return

    database_url = os.environ.get("DATABASE_URL")
    if not database_url:
        raise ValueError("Set DATABASE_URL to the target PostgreSQL database")
    if not shutil.which("psql"):
        raise RuntimeError("psql is required; install the PostgreSQL client tools")

    result = subprocess.run(
        [
            "psql",
            "--no-psqlrc",
            "--set",
            "ON_ERROR_STOP=1",
        ],
        input=build_import_sql(table_rows),
        text=True,
        env=postgres_environment(database_url),
        check=False,
    )
    if result.returncode:
        raise RuntimeError(f"psql import failed with exit code {result.returncode}")
    print("SQLite records imported successfully.")


if __name__ == "__main__":
    try:
        main()
    except (FileNotFoundError, RuntimeError, ValueError, sqlite3.Error) as error:
        print(f"Import failed: {error}", file=sys.stderr)
        sys.exit(1)
