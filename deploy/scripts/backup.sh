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
STAMP="$(date +%Y%m%d-%H%M%S)"

docker compose --env-file .env exec -T mysql \
  mysqldump --single-transaction --routines --triggers --events \
  -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" \
  | gzip -9 > "$BACKUP_DIR/opshub-database-$STAMP.sql.gz"

docker compose --env-file .env exec -T redis \
  redis-cli -a "$REDIS_PASSWORD" SAVE >/dev/null

docker run --rm \
  -v "${COMPOSE_PROJECT_NAME:-opshub}_upload_data:/source:ro" \
  -v "$BACKUP_DIR:/backup" alpine:3.20 \
  tar -czf "/backup/opshub-uploads-$STAMP.tar.gz" -C /source .

docker run --rm \
  -v "${COMPOSE_PROJECT_NAME:-opshub}_redis_data:/source:ro" \
  -v "$BACKUP_DIR:/backup" alpine:3.20 \
  tar -czf "/backup/opshub-redis-$STAMP.tar.gz" -C /source .

sha256sum "$BACKUP_DIR"/*"$STAMP"* > "$BACKUP_DIR/opshub-$STAMP.sha256"
echo "数据库、Redis 和上传文件备份完成：$BACKUP_DIR（批次 $STAMP）"
