#!/usr/bin/env python3
"""Restore a dump into a NEW disposable database, never over the live database."""
import argparse
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

parser = argparse.ArgumentParser()
parser.add_argument("backup", type=Path)
parser.add_argument(
    "--database",
    required=True,
    help="New database name, starting with helpdesk_restore_",
)
args = parser.parse_args()

if not re.fullmatch(r"helpdesk_restore_[a-z0-9_]{1,40}", args.database):
    parser.error(
        "Database name must begin helpdesk_restore_ followed by "
        "1..40 lowercase letters, digits or underscores"
    )

if not args.backup.is_file():
    parser.error("Backup file does not exist")

base = ["docker", "compose", "exec", "-T", "db"]

# Refuse to overwrite an existing database.
subprocess.run(
    base + [
        "sh", "-c",
        'exec createdb -U "$POSTGRES_USER" "$1"',
        "restore", args.database,
    ],
    cwd=ROOT,
    check=True,
)

with args.backup.open("rb") as backup_stream:
    subprocess.run(
        base + [
            "sh", "-c",
            'exec pg_restore -U "$POSTGRES_USER" -d "$1" '
            "--no-owner --no-privileges --exit-on-error",
            "restore", args.database,
        ],
        cwd=ROOT,
        stdin=backup_stream,
        check=True,
    )

subprocess.run(
    base + [
        "sh", "-c",
        'exec psql -U "$POSTGRES_USER" -d "$1" '
        '-v ON_ERROR_STOP=1 '
        '-c "SELECT count(*) AS restored_tickets FROM helpdesk.tickets"',
        "restore", args.database,
    ],
    cwd=ROOT,
    check=True,
)

print(
    "Restored into", args.database,
    "; the live helpdesk database was not changed."
)
