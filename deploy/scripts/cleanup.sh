#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"
set -a
. ./.env
set +a

BACKUP_DIR="${OPSHUB_BACKUP_DIR:-$DEPLOY_DIR/backups}"
mkdir -p "$BACKUP_DIR"
BACKUP_DIR="$(cd "$BACKUP_DIR" && pwd)"
case "$BACKUP_DIR" in
  "$DEPLOY_DIR"/*) ;;
  *) echo "为避免误删，只允许清理 deploy 目录内的备份。当前目录：$BACKUP_DIR" >&2; exit 1 ;;
esac

find "$BACKUP_DIR" -type f -mtime "+${BACKUP_RETENTION_DAYS:-14}" -print -delete
docker compose --env-file .env exec -T backend sh -c \
  'find /data/logs -type f -name "*.log.*" -mtime +14 -print -delete'
echo "备份与归档日志清理完成。"
