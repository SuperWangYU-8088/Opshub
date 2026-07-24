#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

TARGET_VERSION="${1:-}"
if [[ -z "$TARGET_VERSION" && -f .state/previous-version ]]; then
  TARGET_VERSION="$(cat .state/previous-version)"
fi
[[ -n "$TARGET_VERSION" ]] || { echo "未提供回滚版本，且没有 previous-version 记录。" >&2; exit 1; }

docker image inspect "opshub-backend:$TARGET_VERSION" >/dev/null
docker image inspect "opshub-web:$TARGET_VERSION" >/dev/null
sed -i "s/^OPSHUB_VERSION=.*/OPSHUB_VERSION=$TARGET_VERSION/" .env
docker compose --env-file .env up -d --no-build backend web
"$SCRIPT_DIR/health-check.sh"
echo "应用镜像已回滚到：$TARGET_VERSION；数据库回滚需按变更内容单独执行。"
