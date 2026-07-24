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
    --database) DATABASE_BACKUP="${2:-}"; shift 2 ;;
    --uploads) UPLOAD_BACKUP="${2:-}"; shift 2 ;;
    --redis) REDIS_BACKUP="${2:-}"; shift 2 ;;
    *) usage; exit 1 ;;
  esac
done
[[ -n "$DATABASE_BACKUP" && -f "$DATABASE_BACKUP" ]] || { usage; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"
[[ -f .env ]] || { echo "缺少 .env。" >&2; exit 1; }
set -a
. ./.env
set +a

[[ "$MYSQL_DATABASE" =~ ^[A-Za-z0-9_]+$ ]] || { echo "MYSQL_DATABASE 只能包含字母、数字和下划线。" >&2; exit 1; }
for archive in "$DATABASE_BACKUP" "$UPLOAD_BACKUP" "$REDIS_BACKUP"; do
  [[ -z "$archive" || -f "$archive" ]] || { echo "备份文件不存在：$archive" >&2; exit 1; }
done
gzip -t "$DATABASE_BACKUP"
[[ -z "$UPLOAD_BACKUP" ]] || tar -tzf "$UPLOAD_BACKUP" >/dev/null
[[ -z "$REDIS_BACKUP" ]] || tar -tzf "$REDIS_BACKUP" >/dev/null

BACKUP_DIR="$(cd "$(dirname "$DATABASE_BACKUP")" && pwd)"
DATABASE_NAME="$(basename "$DATABASE_BACKUP")"
STAMP="${DATABASE_NAME#opshub-database-}"
STAMP="${STAMP%.sql.gz}"
CHECKSUM_FILE="$BACKUP_DIR/opshub-$STAMP.sha256"
if [[ -f "$CHECKSUM_FILE" ]]; then
  verify_checksum() {
    local archive="$1"
    [[ -z "$archive" ]] && return 0
    local archive_name expected
    archive_name="$(basename "$archive")"
    expected="$(awk -v name="$archive_name" '$2 == name || $2 == "*" name { print $1; exit }' "$CHECKSUM_FILE")"
    [[ -n "$expected" ]] || { echo "校验清单中没有文件：$archive_name" >&2; exit 1; }
    printf '%s  %s\n' "$expected" "$archive_name" | (cd "$(dirname "$archive")" && sha256sum -c -)
  }
  verify_checksum "$DATABASE_BACKUP"
  verify_checksum "$UPLOAD_BACKUP"
  verify_checksum "$REDIS_BACKUP"
else
  echo "未找到同批次校验文件：$CHECKSUM_FILE" >&2
  exit 1
fi

TEMP_DATABASE="${MYSQL_DATABASE}_restore_$(date +%H%M%S)"
restore_failed() {
  docker compose --env-file .env exec -T mysql \
    mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "DROP DATABASE IF EXISTS \`$TEMP_DATABASE\`;" >/dev/null 2>&1 || true
  docker compose --env-file .env up -d redis web >/dev/null || true
  echo "恢复失败，后端保持停止。请检查数据库后手动启动 backend。" >&2
}

if [[ "${SKIP_PRE_RESTORE_BACKUP:-NO}" != "YES" ]]; then
  OPSHUB_BACKUP_LEAVE_BACKEND_STOPPED=YES "$SCRIPT_DIR/backup.sh"
  trap restore_failed ERR INT TERM
else
  docker compose --env-file .env stop backend >/dev/null
  trap restore_failed ERR INT TERM
fi

docker compose --env-file .env exec -T mysql \
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "DROP DATABASE IF EXISTS \`$TEMP_DATABASE\`; CREATE DATABASE \`$TEMP_DATABASE\` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;"
gunzip -c "$DATABASE_BACKUP" | docker compose --env-file .env exec -T mysql \
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$TEMP_DATABASE"
TABLE_COUNT="$(docker compose --env-file .env exec -T mysql mysql -N -uroot -p"$MYSQL_ROOT_PASSWORD" \
  -e "SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA='$TEMP_DATABASE';")"
[[ "$TABLE_COUNT" -gt 0 ]] || { echo "临时数据库验证失败：没有数据表。" >&2; exit 1; }

docker compose --env-file .env stop backend redis >/dev/null
docker compose --env-file .env exec -T mysql \
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "DROP DATABASE IF EXISTS \`$MYSQL_DATABASE\`; CREATE DATABASE \`$MYSQL_DATABASE\` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;"
gunzip -c "$DATABASE_BACKUP" | docker compose --env-file .env exec -T mysql \
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"

restore_volume() {
  local archive="$1"
  local volume="$2"
  [[ -z "$archive" ]] && return 0
  local archive_dir archive_name
  archive_dir="$(cd "$(dirname "$archive")" && pwd)"
  archive_name="$(basename "$archive")"
  docker run --rm -v "$volume:/target" -v "$archive_dir:/backup:ro" alpine:3.20 \
    sh -c 'find /target -mindepth 1 -maxdepth 1 -exec rm -rf -- {} + && tar -xzf "/backup/$1" -C /target' sh "$archive_name"
}

restore_volume "$UPLOAD_BACKUP" "${COMPOSE_PROJECT_NAME:-opshub}_upload_data"
restore_volume "$REDIS_BACKUP" "${COMPOSE_PROJECT_NAME:-opshub}_redis_data"

docker compose --env-file .env exec -T mysql \
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "DROP DATABASE IF EXISTS \`$TEMP_DATABASE\`;"
docker compose --env-file .env up -d redis backend web >/dev/null
trap - ERR INT TERM
"$SCRIPT_DIR/health-check.sh"
echo "恢复完成。"
