#!/usr/bin/env bash
set -Eeuo pipefail

[[ $# -eq 1 ]] || { echo "用法：$0 <新版本号>" >&2; exit 1; }
NEW_VERSION="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$DEPLOY_DIR"

set -a
. ./.env
set +a
PREVIOUS_VERSION="${OPSHUB_VERSION:-1.0.0}"
mkdir -p .state
printf '%s\n' "$PREVIOUS_VERSION" > .state/previous-version

"$SCRIPT_DIR/backup.sh"
sed -i "s/^OPSHUB_VERSION=.*/OPSHUB_VERSION=$NEW_VERSION/" .env
docker compose --env-file .env up -d --build
"$SCRIPT_DIR/health-check.sh"
echo "升级完成：$PREVIOUS_VERSION -> $NEW_VERSION"
