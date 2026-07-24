#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

if grep -R --include='*.java' --exclude-dir=target --exclude-dir=node_modules -n '@Anonymous' pmhub-boot; then
  echo "检测到匿名 Java 接口，安全回归失败。" >&2
  exit 1
fi

if grep -R --include='*.java' --exclude-dir=target -n 'addAllowedOriginPattern("\*")' pmhub-boot; then
  echo "检测到允许任意来源的 CORS 配置。" >&2
  exit 1
fi

grep -q '@PreAuthorize' pmhub-boot/pmhub-admin/src/main/java/com/laigeoffer/pmhub/web/controller/project/ProjectFileController.java
grep -q 'requireTaskVerify' pmhub-boot/pmhub-admin/src/main/java/com/laigeoffer/pmhub/web/controller/project/ProjectTaskController.java
grep -q 'businessKey(workOrderId.toString())' pmhub-boot/pmhub-workflow/src/main/java/com/laigeoffer/pmhub/workflow/service/impl/WfProcessServiceImpl.java

echo "匿名入口、对象鉴权、状态验证和流程业务键源码回归检查通过。"
