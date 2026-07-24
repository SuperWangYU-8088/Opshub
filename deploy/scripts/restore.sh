#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  echo "用法：RESTORE_CONFIRM=YES $0 --database <sql.gz> [--uploads <tar.gz>] [--redis <tar.gz>]" >&2
}

[[ "${RESTORE_CONFIRM:-}" == "YES" ]] || { echo "必须设置 RESTORE_CONFIRM=YES。" >&2; exit 1; }

DATABASE_BACKUP=""
UPLOAD_BACKUP=""
REDIS_BACKUP=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --database) DATABASE_BACKUP="$2"; shift 2 ;;
    --uploads) UPLOAD_BACKUP="$2"; shift 2 ;;
    --redis) REDIS_BACKUP="$2"; shift 2 ;;
    *) usage; exit 1 ;;
  esac
done
[[ -n "$DATABASE_BACKUP" && -f "$DATABASE_BACKUP" ]] || { usage; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"
set -a
. ./.env
set +a

restart_services() {
  docker compose --env-file .env up -d redis backend web >/dev/null
}
trap restart_services ERR

# 恢复 Redis 持久化文件时必须先停止 Redis；同时停止后端，避免恢复过程中继续写库或缓存。
docker compose --env-file .env stop backend redis

gunzip -c "$DATABASE_BACKUP" | docker compose --env-file .env exec -T mysql \
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"

restore_volume() {
  local archive="$1"
  local volume="$2"
  [[ -z "$archive" ]] && return 0
  [[ -f "$archive" ]] || { echo "备份文件不存在：$archive" >&2; exit 1; }
  local archive_dir archive_name
  archive_dir="$(cd "$(dirname "$archive")" && pwd)"
  archive_name="$(basename "$archive")"
  docker run --rm -v "$volume:/target" -v "$archive_dir:/backup:ro" alpine:3.20 \
    sh -c 'find /target -mindepth 1 -maxdepth 1 -exec rm -rf -- {} + && tar -xzf "/backup/$1" -C /target' sh "$archive_name"
}

restore_volume "$UPLOAD_BACKUP" "${COMPOSE_PROJECT_NAME:-opshub}_upload_data"
restore_volume "$REDIS_BACKUP" "${COMPOSE_PROJECT_NAME:-opshub}_redis_data"

restart_services
trap - ERR
"$SCRIPT_DIR/health-check.sh"
echo "恢复完成。"
