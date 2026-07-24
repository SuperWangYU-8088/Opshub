#!/usr/bin/env bash
set -Eeuo pipefail

[[ $# -eq 1 ]] || { echo "用法：$0 <新版本号>" >&2; exit 1; }
NEW_VERSION="$1"
[[ "$NEW_VERSION" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "版本号只能包含字母、数字、点、下划线和连字符。" >&2; exit 1; }
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

set -a
. ./.env
set +a
PREVIOUS_VERSION="${OPSHUB_VERSION:-1.0.0}"
mkdir -p .state
printf '%s\n' "$PREVIOUS_VERSION" > .state/previous-version

rollback_on_error() {
  echo "升级失败，正在恢复应用镜像版本：$PREVIOUS_VERSION" >&2
  sed -i "s/^OPSHUB_VERSION=.*/OPSHUB_VERSION=$PREVIOUS_VERSION/" .env
  docker compose --env-file .env up -d --no-build backend web >/dev/null || true
}
trap rollback_on_error ERR

"$SCRIPT_DIR/backup.sh"
"$SCRIPT_DIR/apply-phase5.sh"
sed -i "s/^OPSHUB_VERSION=.*/OPSHUB_VERSION=$NEW_VERSION/" .env
docker compose --env-file .env up -d --build backend web
"$SCRIPT_DIR/health-check.sh"
trap - ERR
echo "升级完成：$PREVIOUS_VERSION -> $NEW_VERSION"
