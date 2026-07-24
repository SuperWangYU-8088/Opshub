#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$DEPLOY_DIR/.." && pwd)"
cd "$DEPLOY_DIR"
set -a
. ./.env
set +a

SQL_FILE="${1:-$ROOT_DIR/pmhub-boot/sql/opshub_phase2.sql}"
[[ -f "$SQL_FILE" ]] || { echo "升级 SQL 不存在：$SQL_FILE" >&2; exit 1; }

"$SCRIPT_DIR/backup.sh"
docker compose --env-file .env exec -T mysql \
  mysql --default-character-set=utf8mb4 -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" < "$SQL_FILE"

docker compose --env-file .env exec -T mysql \
  mysql --default-character-set=utf8mb4 -N -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" \
  -e "SELECT 'roles',COUNT(*) FROM sys_role WHERE role_id IN (1,201,202,203) AND status='0' AND del_flag='0'; SELECT 'work_order_types',COUNT(*) FROM sys_dict_data WHERE dict_type='ops_work_order_type' AND status='0';"

docker compose --env-file .env restart backend
"$SCRIPT_DIR/health-check.sh"
