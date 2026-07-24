#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"
[[ -f .env ]] || { echo "缺少 .env。" >&2; exit 1; }
set -a
. ./.env
set +a

BACKUP_DIR="${OPSHUB_BACKUP_DIR:-$DEPLOY_DIR/backups}"
mkdir -p "$BACKUP_DIR"
BACKUP_DIR="$(cd "$BACKUP_DIR" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
STAGING_DIR="$(mktemp -d "$BACKUP_DIR/.opshub-$STAMP.XXXXXX")"
BACKEND_STOPPED=0
BACKEND_WAS_RUNNING=0
BACKUP_COMPLETE=0
LEAVE_BACKEND_STOPPED="${OPSHUB_BACKUP_LEAVE_BACKEND_STOPPED:-NO}"

cleanup() {
  rm -rf -- "$STAGING_DIR"
  if [[ "$BACKEND_STOPPED" == "1" && "$BACKEND_WAS_RUNNING" == "1"
        && ( "$BACKUP_COMPLETE" != "1" || "$LEAVE_BACKEND_STOPPED" != "YES" ) ]]; then
    docker compose --env-file .env up -d backend >/dev/null || true
  fi
}
trap cleanup EXIT

# Stop application writes for the complete snapshot so database, Redis and attachments form one recoverable batch.
if docker compose --env-file .env ps --status running --services | grep -qx backend; then
  BACKEND_WAS_RUNNING=1
  docker compose --env-file .env stop backend >/dev/null
  BACKEND_STOPPED=1
fi

docker compose --env-file .env exec -T mysql \
  mysqldump --single-transaction --quick --routines --triggers --events \
  -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" \
  | gzip -9 > "$STAGING_DIR/opshub-database-$STAMP.sql.gz"
gzip -t "$STAGING_DIR/opshub-database-$STAMP.sql.gz"

docker compose --env-file .env exec -T redis \
  redis-cli -a "$REDIS_PASSWORD" SAVE >/dev/null
docker compose --env-file .env cp redis:/data/dump.rdb "$STAGING_DIR/dump.rdb" >/dev/null
tar -czf "$STAGING_DIR/opshub-redis-$STAMP.tar.gz" -C "$STAGING_DIR" dump.rdb
rm -f "$STAGING_DIR/dump.rdb"

docker run --rm \
  -v "${COMPOSE_PROJECT_NAME:-opshub}_upload_data:/source:ro" \
  -v "$STAGING_DIR:/backup" alpine:3.20 \
  tar -czf "/backup/opshub-uploads-$STAMP.tar.gz" -C /source .
(
  cd "$STAGING_DIR"
  sha256sum "opshub-database-$STAMP.sql.gz" "opshub-redis-$STAMP.tar.gz" "opshub-uploads-$STAMP.tar.gz" \
    > "opshub-$STAMP.sha256"
  sha256sum -c "opshub-$STAMP.sha256"
)

find "$STAGING_DIR" -maxdepth 1 -type f -exec mv -t "$BACKUP_DIR" -- {} +
BACKUP_COMPLETE=1

if [[ "$BACKEND_WAS_RUNNING" == "1" && "$LEAVE_BACKEND_STOPPED" != "YES" ]]; then
  docker compose --env-file .env up -d backend >/dev/null
  BACKEND_STOPPED=0
  "$SCRIPT_DIR/health-check.sh"
fi

if [[ -n "${OPSHUB_BACKUP_SYNC_TARGET:-}" ]]; then
  command -v rsync >/dev/null 2>&1 || { echo "配置了备份同步目标，但未安装 rsync。" >&2; exit 1; }
  rsync -a "$BACKUP_DIR/" "$OPSHUB_BACKUP_SYNC_TARGET/"
fi

echo "数据库、Redis 和上传文件备份完成：$BACKUP_DIR（批次 $STAMP）"
