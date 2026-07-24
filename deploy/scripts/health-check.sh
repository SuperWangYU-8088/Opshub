#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

set -a
. ./.env
set +a
BASE_URL="${1:-${OPSHUB_BASE_URL:-http://127.0.0.1:${OPSHUB_HTTP_PORT:-18081}}}"

docker compose --env-file .env ps

for service in mysql redis backend web; do
  container_id="$(docker compose --env-file .env ps -q "$service")"
  [[ -n "$container_id" ]] || { echo "服务未创建：$service" >&2; exit 1; }
  status="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$container_id")"
  [[ "$status" == "healthy" || "$status" == "running" ]] || { echo "服务异常：$service=$status" >&2; exit 1; }
done

test "$(curl -sS -o /dev/null -w '%{http_code}' "$BASE_URL/")" = "200"
test "$(curl -sS -o /dev/null -w '%{http_code}' "$BASE_URL/prod-api/captchaImage")" = "200"
test "$(curl -sS -o /dev/null -w '%{http_code}' "$BASE_URL/prod-api/druid/index.html")" = "404"
test "$(curl -sS -o /dev/null -w '%{http_code}' "$BASE_URL/prod-api/swagger-ui/index.html")" = "404"

echo "HTTP、后端健康检查及敏感入口封禁均通过：$BASE_URL"
df -h "$DEPLOY_DIR"
