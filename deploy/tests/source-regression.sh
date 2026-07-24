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
grep -q 'requireTaskTransition' pmhub-boot/pmhub-admin/src/main/java/com/laigeoffer/pmhub/web/controller/project/ProjectTaskController.java
grep -q 'businessKey(workOrderId.toString())' pmhub-boot/pmhub-workflow/src/main/java/com/laigeoffer/pmhub/workflow/service/impl/WfProcessServiceImpl.java
! grep -q '"/profile/\*\*"' pmhub-boot/pmhub-framework/src/main/java/com/laigeoffer/pmhub/framework/config/SecurityConfig.java
! grep -q '"html", "htm"' pmhub-boot/pmhub-common/src/main/java/com/laigeoffer/pmhub/common/utils/file/MimeTypeUtils.java
grep -q 'parent.resolve(requestedName).normalize()' pmhub-boot/pmhub-project/src/main/java/com/laigeoffer/pmhub/project/service/impl/ProjectFileServiceImpl.java
grep -q 'projectTask.setOpsStatus(null)' pmhub-boot/pmhub-project/src/main/java/com/laigeoffer/pmhub/project/service/impl/ProjectTaskServiceImpl.java
grep -q 'PasswordPolicy.validate' pmhub-boot/pmhub-admin/src/main/java/com/laigeoffer/pmhub/web/controller/system/SysProfileController.java
grep -q 'deleteUserTokens' pmhub-boot/pmhub-framework/src/main/java/com/laigeoffer/pmhub/framework/web/service/TokenService.java
grep -q 'SPRING_PROFILES_ACTIVE.*prod' deploy/compose.yaml
grep -q 'return 308 https' deploy/nginx/opshub.conf
grep -q 'path: "/welcome"' pmhub-boot/pmhub-ui/src/router/index.js

echo "匿名入口、对象鉴权、状态验证和流程业务键源码回归检查通过。"
