#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$DEPLOY_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

set -a
. ./.env
set +a

SQL_FILE="${OPSHUB_PHASE5_SQL_FILE:-$ROOT_DIR/pmhub-boot/sql/opshub_phase5.sql}"
[[ -f "$SQL_FILE" ]] || { echo "升级脚本不存在：$SQL_FILE" >&2; exit 1; }

docker compose --env-file .env exec -T mysql \
  mysql --default-character-set=utf8mb4 -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" < "$SQL_FILE"

docker compose --env-file .env exec -T mysql \
  mysql --default-character-set=utf8mb4 -N -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" \
  -e "SELECT COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='pmhub_project_task' AND COLUMN_NAME='ops_status';"

echo "第五阶段数据库升级完成。"
