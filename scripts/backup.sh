#!/usr/bin/env bash
#
# Nightly Immich backup: Postgres dump + photo library sync.
#
# Usage:
#   BACKUP_DIR=/mnt/backup/immich ./scripts/backup.sh
#
# Environment:
#   BACKUP_DIR        (required) destination folder, ideally a second disk
#   KEEP_DB_DUMPS     number of DB dumps to retain (default: 14)
#   SKIP_LIBRARY_SYNC set to 1 to skip the rsync of the photo library
#
# Cron example (nightly at 03:00):
#   0 3 * * * BACKUP_DIR=/mnt/backup/immich /path/to/TheAye/scripts/backup.sh >> /var/log/immich-backup.log 2>&1

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KEEP_DB_DUMPS="${KEEP_DB_DUMPS:-14}"

if [[ -z "${BACKUP_DIR:-}" ]]; then
    echo "ERROR: BACKUP_DIR is not set. Example: BACKUP_DIR=/mnt/backup/immich $0" >&2
    exit 1
fi

if [[ ! -f "$REPO_DIR/.env" ]]; then
    echo "ERROR: $REPO_DIR/.env not found — run this from a configured deployment." >&2
    exit 1
fi

# Read UPLOAD_LOCATION and DB_USERNAME from .env without sourcing arbitrary code.
env_get() {
    sed -n "s/^$1=//p" "$REPO_DIR/.env" | tail -n1
}
UPLOAD_LOCATION="$(env_get UPLOAD_LOCATION)"
DB_USERNAME="$(env_get DB_USERNAME)"
DB_USERNAME="${DB_USERNAME:-postgres}"

mkdir -p "$BACKUP_DIR/db"

# --- 1. Database dump (albums, people, metadata, users) -----------------
STAMP="$(date +%Y-%m-%d_%H%M%S)"
DUMP="$BACKUP_DIR/db/immich-db-$STAMP.sql.gz"
echo "[$(date -Is)] dumping database to $DUMP"
docker exec -t immich_postgres pg_dumpall --clean --if-exists --username="$DB_USERNAME" \
    | gzip > "$DUMP.tmp"
mv "$DUMP.tmp" "$DUMP"

# Retention: keep the newest $KEEP_DB_DUMPS dumps.
ls -1t "$BACKUP_DIR"/db/immich-db-*.sql.gz 2>/dev/null \
    | tail -n +"$((KEEP_DB_DUMPS + 1))" \
    | xargs -r rm --

# --- 2. Photo library sync ----------------------------------------------
if [[ "${SKIP_LIBRARY_SYNC:-0}" != "1" ]]; then
    if [[ -z "$UPLOAD_LOCATION" || ! -d "$UPLOAD_LOCATION" ]]; then
        echo "ERROR: UPLOAD_LOCATION ('$UPLOAD_LOCATION') from .env is not a directory." >&2
        exit 1
    fi
    echo "[$(date -Is)] syncing library $UPLOAD_LOCATION -> $BACKUP_DIR/library"
    # No --delete: a bad/compromised source can't wipe your backup copy.
    # Reclaim space from deliberately deleted photos occasionally by re-syncing
    # with --delete by hand once you're sure the library is in a good state.
    rsync -a "$UPLOAD_LOCATION/" "$BACKUP_DIR/library/"
fi

echo "[$(date -Is)] backup complete"
