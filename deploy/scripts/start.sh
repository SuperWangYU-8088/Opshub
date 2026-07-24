#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

[[ -f .env ]] || { echo "缺少 .env，请先复制 .env.example 并替换密码。" >&2; exit 1; }
if grep -q 'CHANGE_ME' .env; then
  echo ".env 仍包含 CHANGE_ME，拒绝启动。" >&2
  exit 1
fi
[[ -f artifacts/opshub.jar && -f artifacts/web/index.html ]] || {
  echo "缺少构建产物，请先执行 scripts/build.sh 或 scripts/build.ps1。" >&2
  exit 1
}

docker compose --env-file .env config --quiet
docker compose --env-file .env up -d --build
"$SCRIPT_DIR/health-check.sh"
