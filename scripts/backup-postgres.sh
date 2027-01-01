#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

CONTAINER="homelab-postgres"
DB_USER="linkding"
DB_NAME="linkding"
BACKUP_DIR="backups"
KEEP_DAYS=7
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
OUT_FILE="${BACKUP_DIR}/${DB_NAME}-${TIMESTAMP}.sql.gz"

if [[ "${1:-}" == "--dry-run" ]]; then
  echo "[DRY RUN] Would dump ${DB_NAME} (user ${DB_USER}) from ${CONTAINER} to ${OUT_FILE}"
  echo "[DRY RUN] Would delete backups older than ${KEEP_DAYS} days in ${BACKUP_DIR}"
  exit 0
fi

mkdir -p "${BACKUP_DIR}"

if ! docker ps --format '{{.Names}}' | grep -qx "${CONTAINER}"; then
  echo "Error: container ${CONTAINER} is not running." >&2
  exit 1
fi

echo "==> Backing up ${DB_NAME} to ${OUT_FILE}..."
docker exec "${CONTAINER}" pg_dump -U "${DB_USER}" "${DB_NAME}" | gzip >"${OUT_FILE}"

echo "==> Pruning backups older than ${KEEP_DAYS} days..."
find "${BACKUP_DIR}" -name "${DB_NAME}-*.sql.gz" -type f -mtime "+${KEEP_DAYS}" -delete

echo "==> Backup complete:"
ls -lh "${OUT_FILE}"
