#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$DEPLOY_DIR/.." && pwd)"
ARTIFACT_DIR="$DEPLOY_DIR/artifacts"
MAVEN_BIN="${MAVEN_BIN:-mvn}"

command -v "$MAVEN_BIN" >/dev/null 2>&1 || { echo "未找到 Maven：$MAVEN_BIN" >&2; exit 1; }
command -v node >/dev/null 2>&1 || { echo "未找到 Node.js 16" >&2; exit 1; }
command -v npm >/dev/null 2>&1 || { echo "未找到 npm" >&2; exit 1; }

node_major="$(node -p 'process.versions.node.split(`.`)[0]')"
if [[ "$node_major" != "16" ]]; then
  echo "当前 Node.js 主版本为 $node_major，必须使用 Node.js 16。" >&2
  exit 1
fi

mkdir -p "$ARTIFACT_DIR/web"

(
  cd "$ROOT_DIR/pmhub-boot"
  "$MAVEN_BIN" -pl pmhub-admin -am clean package -DskipTests
)

(
  cd "$ROOT_DIR/pmhub-boot/pmhub-ui"
  npm ci
  npm run build:prod
)

web_target="$(cd "$ARTIFACT_DIR" && pwd)/web"
case "$web_target" in
  "$ARTIFACT_DIR"/*) ;;
  *) echo "前端产物目录校验失败：$web_target" >&2; exit 1 ;;
esac
find "$web_target" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
cp "$ROOT_DIR/pmhub-boot/pmhub-admin/target/pmhub-admin.jar" "$ARTIFACT_DIR/opshub.jar"
cp -R "$ROOT_DIR/pmhub-boot/pmhub-ui/dist/." "$ARTIFACT_DIR/web/"

sha256sum "$ARTIFACT_DIR/opshub.jar" "$ARTIFACT_DIR/web/index.html" > "$ARTIFACT_DIR/SHA256SUMS"
echo "构建完成：$ARTIFACT_DIR"
