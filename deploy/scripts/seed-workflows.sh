#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKFLOW_DIR="$DEPLOY_DIR/workflows"

: "${OPSHUB_BASE_URL:?必须设置 OPSHUB_BASE_URL，例如 http://127.0.0.1:18081/prod-api}"
: "${OPSHUB_ADMIN_USERNAME:?必须设置 OPSHUB_ADMIN_USERNAME}"
: "${OPSHUB_ADMIN_PASSWORD:?必须设置 OPSHUB_ADMIN_PASSWORD}"

command -v curl >/dev/null 2>&1 || { echo "缺少 curl" >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "缺少 python3" >&2; exit 1; }

BASE_URL="${OPSHUB_BASE_URL%/}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

python3 - "$OPSHUB_ADMIN_USERNAME" "$OPSHUB_ADMIN_PASSWORD" > "$TMP_DIR/login.json" <<'PY'
import json, sys
print(json.dumps({"username": sys.argv[1], "password": sys.argv[2], "code": "", "uuid": ""}, ensure_ascii=False))
PY

curl -fsS -H 'Content-Type: application/json' \
  --data-binary @"$TMP_DIR/login.json" "$BASE_URL/login" > "$TMP_DIR/login-response.json"

TOKEN="$(python3 - "$TMP_DIR/login-response.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
if data.get("code") != 200 or not data.get("token"):
    raise SystemExit("管理员登录失败：" + str(data.get("msg")))
print(data["token"])
PY
)"
AUTH_HEADER="Authorization: Bearer $TOKEN"

check_response() {
  python3 - "$1" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
if data.get("code") != 200:
    raise SystemExit("接口调用失败：" + str(data.get("msg")))
PY
}

find_model() {
  local model_key="$1"
  local output="$2"
  curl -fsS -H "$AUTH_HEADER" \
    "$BASE_URL/workflow/model/list?pageNum=1&pageSize=20&modelKey=$model_key" > "$output"
  check_response "$output"
}

deploy_one() {
  local model_key="$1"
  local model_name="$2"
  local xml_file="$3"
  local list_file="$TMP_DIR/${model_key}-list.json"
  local model_id deployed

  find_model "$model_key" "$list_file"
  read -r model_id deployed < <(python3 - "$list_file" "$model_key" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
rows = [row for row in data.get("rows", []) if row.get("modelKey") == sys.argv[2]]
if not rows:
    print("NONE false")
else:
    row = rows[0]
    print(row.get("modelId"), str(bool(row.get("deployed"))).lower())
PY
)

  if [[ "$model_id" != "NONE" && "$deployed" == "true" && "${FORCE_WORKFLOW_REDEPLOY:-0}" != "1" ]]; then
    echo "流程已部署，跳过：$model_name ($model_key)"
    return 0
  fi

  if [[ "$model_id" == "NONE" ]]; then
    python3 - "$model_key" "$model_name" > "$TMP_DIR/${model_key}-add.json" <<'PY'
import json, sys
print(json.dumps({
    "modelKey": sys.argv[1],
    "modelName": sys.argv[2],
    "category": "ops_change",
    "description": "OpsHub 第一版预置运维变更审批流程"
}, ensure_ascii=False))
PY
    curl -fsS -H "$AUTH_HEADER" -H 'Content-Type: application/json' \
      --data-binary @"$TMP_DIR/${model_key}-add.json" \
      "$BASE_URL/workflow/model" > "$TMP_DIR/${model_key}-add-response.json"
    check_response "$TMP_DIR/${model_key}-add-response.json"
    model_id="$(python3 - "$TMP_DIR/${model_key}-add-response.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1], encoding="utf-8"))["data"]["modelId"])
PY
)"
  fi

  python3 - "$model_id" "$xml_file" > "$TMP_DIR/${model_key}-save.json" <<'PY'
import json, sys
xml = open(sys.argv[2], encoding="utf-8").read()
print(json.dumps({"modelId": sys.argv[1], "bpmnXml": xml, "newVersion": False}, ensure_ascii=False))
PY
  curl -fsS -H "$AUTH_HEADER" -H 'Content-Type: application/json' \
    --data-binary @"$TMP_DIR/${model_key}-save.json" \
    "$BASE_URL/workflow/model/save" > "$TMP_DIR/${model_key}-save-response.json"
  check_response "$TMP_DIR/${model_key}-save-response.json"

  curl -fsS -X POST -H "$AUTH_HEADER" \
    "$BASE_URL/workflow/model/deploy?modelId=$model_id" > "$TMP_DIR/${model_key}-deploy-response.json"
  check_response "$TMP_DIR/${model_key}-deploy-response.json"
  echo "流程部署完成：$model_name ($model_key)"
}

deploy_one "ops_production_release" "生产发布申请" "$WORKFLOW_DIR/production-release.bpmn20.xml"
deploy_one "ops_database_change" "数据库变更申请" "$WORKFLOW_DIR/database-change.bpmn20.xml"
deploy_one "ops_server_access" "服务器权限申请" "$WORKFLOW_DIR/server-access.bpmn20.xml"

curl -fsS -H "$AUTH_HEADER" \
  "$BASE_URL/workflow/process/list?pageNum=1&pageSize=100" > "$TMP_DIR/process-list.json"
check_response "$TMP_DIR/process-list.json"
python3 - "$TMP_DIR/process-list.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
expected = {"ops_production_release", "ops_database_change", "ops_server_access"}
rows = [row for row in data.get("rows", []) if row.get("processKey") in expected]
names = sorted(row.get("processName") or row.get("name") or "" for row in rows)
if {row.get("processKey") for row in rows} != expected:
    raise SystemExit("可发起流程不足 3 个：" + str(names))
print("可发起流程验收通过：" + "、".join(names))
PY
