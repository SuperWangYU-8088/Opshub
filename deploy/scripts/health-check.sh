#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

set -a
. ./.env
set +a
HTTP_URL="${OPSHUB_HTTP_URL:-http://127.0.0.1:${OPSHUB_HTTP_PORT:-18081}}"
HTTPS_URL="${OPSHUB_HTTPS_URL:-https://127.0.0.1:${OPSHUB_HTTPS_PORT:-18443}}"
BASE_URL="${1:-${OPSHUB_BASE_URL:-$HTTPS_URL}}"

docker compose --env-file .env ps

for service in mysql redis backend web; do
  container_id="$(docker compose --env-file .env ps -q "$service")"
  [[ -n "$container_id" ]] || { echo "服务未创建：$service" >&2; exit 1; }
  status=""
  for _ in $(seq 1 60); do
    status="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$container_id")"
    [[ "$status" == "healthy" || "$status" == "running" ]] && break
    [[ "$status" == "unhealthy" || "$status" == "exited" || "$status" == "dead" ]] && break
    sleep 2
  done
  [[ "$status" == "healthy" || "$status" == "running" ]] || { echo "服务异常：$service=$status" >&2; exit 1; }
done

test "$(curl -sS -o /dev/null -w '%{http_code}' "$HTTP_URL/")" = "308"
test "$(curl -ksS -o /dev/null -w '%{http_code}' "$BASE_URL/")" = "200"
test "$(curl -ksS -o /dev/null -w '%{http_code}' "$BASE_URL/prod-api/captchaImage")" = "200"
test "$(curl -ksS -o /dev/null -w '%{http_code}' "$BASE_URL/prod-api/druid/index.html")" = "404"
test "$(curl -ksS -o /dev/null -w '%{http_code}' "$BASE_URL/prod-api/swagger-ui/index.html")" = "404"
test "$(curl -ksS -o /dev/null -w '%{http_code}' "$HTTPS_URL/")" = "200"
curl -ksSI "$HTTPS_URL/" | grep -qi '^Strict-Transport-Security:'
curl -ksSI "$HTTPS_URL/" | grep -qi '^Content-Security-Policy:'

echo "HTTP/HTTPS、后端健康检查、安全响应头及敏感入口封禁均通过：$BASE_URL / $HTTPS_URL"
df -h "$DEPLOY_DIR"
