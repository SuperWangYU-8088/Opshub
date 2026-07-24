#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

set -a
. ./.env
set +a

"$DEPLOY_DIR/scripts/backup.sh"

BACKUP_DIR="${OPSHUB_BACKUP_DIR:-$DEPLOY_DIR/backups}"
BACKUP_DIR="$(cd "$BACKUP_DIR" && pwd)"
DATABASE_BACKUP="$(find "$BACKUP_DIR" -maxdepth 1 -type f -name 'opshub-database-*.sql.gz' -printf '%T@ %p\n' \
  | sort -nr | head -1 | cut -d' ' -f2-)"
[[ -n "$DATABASE_BACKUP" ]] || { echo "没有找到数据库备份。" >&2; exit 1; }

STAMP="$(basename "$DATABASE_BACKUP")"
STAMP="${STAMP#opshub-database-}"
STAMP="${STAMP%.sql.gz}"

RESTORE_CONFIRM=YES "$DEPLOY_DIR/scripts/restore.sh" \
  --database "$DATABASE_BACKUP" \
  --uploads "$BACKUP_DIR/opshub-uploads-$STAMP.tar.gz" \
  --redis "$BACKUP_DIR/opshub-redis-$STAMP.tar.gz"

echo "备份恢复验收通过：$STAMP"
