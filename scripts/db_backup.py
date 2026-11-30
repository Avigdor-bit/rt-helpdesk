#!/usr/bin/env python3
"""Back up the local Compose database using PostgreSQL custom format."""
import argparse
import os
import subprocess
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

parser = argparse.ArgumentParser()
parser.add_argument(
    "--output",
    type=Path,
    default=ROOT / "backups" / (
        datetime.now(timezone.utc).strftime("helpdesk-%Y%m%dT%H%M%S%fZ.dump")
    ),
)
args = parser.parse_args()

args.output.parent.mkdir(parents=True, exist_ok=True)
fd = os.open(args.output, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)

try:
    with os.fdopen(fd, "wb") as output:
        subprocess.run(
            [
                "docker", "compose", "exec", "-T", "db",
                "sh", "-c",
                'exec pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" '
                '--schema=helpdesk --format=custom --no-owner --no-privileges',
            ],
            cwd=ROOT,
            stdout=output,
            check=True,
        )

    if args.output.stat().st_size == 0:
        raise RuntimeError("Backup file is empty")

except BaseException:
    args.output.unlink(missing_ok=True)
    raise

print(args.output.resolve())
