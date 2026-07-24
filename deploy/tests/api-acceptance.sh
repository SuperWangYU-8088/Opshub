#!/usr/bin/env bash
set -Eeuo pipefail

HTTP_URL="${OPSHUB_HTTP_URL:-http://127.0.0.1:18081}"
HTTPS_URL="${OPSHUB_HTTPS_URL:-https://127.0.0.1:18443}"
BASE_URL="${OPSHUB_BASE_URL:-$HTTPS_URL}"
USERNAME="${OPSHUB_ACCEPTANCE_USERNAME:-}"
PASSWORD="${OPSHUB_ACCEPTANCE_PASSWORD:-}"
[[ -n "$USERNAME" && -n "$PASSWORD" ]] || {
  echo "必须设置 OPSHUB_ACCEPTANCE_USERNAME 和 OPSHUB_ACCEPTANCE_PASSWORD。" >&2
  exit 1
}

expect_status() {
  local expected="$1"
  local url="$2"
  shift 2
  local actual
  actual="$(curl -ksS -o /dev/null -w '%{http_code}' "$@" "$url")"
  [[ "$actual" == "$expected" ]] || { echo "状态码不符：$url，期望 $expected，实际 $actual" >&2; exit 1; }
}

expect_unauthorized() {
  local url="$1"
  shift
  local response status body
  response="$(curl -ksS -w $'\n%{http_code}' "$@" "$url")"
  status="${response##*$'\n'}"
  body="${response%$'\n'*}"
  [[ "$status" == "401" || "$body" == *'"code":401'* ]] || {
    echo "匿名请求未被拦截：$url，HTTP $status" >&2
    exit 1
  }
}

expect_blocked() {
  local url="$1"
  local actual
  actual="$(curl -ksS -o /dev/null -w '%{http_code}' "$url")"
  [[ "$actual" == "401" || "$actual" == "403" || "$actual" == "404" ]] || {
    echo "危险入口未被封禁：$url，HTTP $actual" >&2
    exit 1
  }
}

expect_status 308 "$HTTP_URL/"
expect_status 200 "$BASE_URL/"
expect_status 200 "$BASE_URL/prod-api/captchaImage"
expect_unauthorized "$BASE_URL/prod-api/project/file/download?projectFileId=invalid&fileUrl=invalid" -X POST
expect_unauthorized "$BASE_URL/prod-api/project/file/batchDownload?projectFileIds=invalid" -X POST
expect_unauthorized "$BASE_URL/prod-api/monitor/cache/clearCacheAll" -X DELETE
expect_blocked "$BASE_URL/prod-api/profile/project/not-found.html"
expect_blocked "$BASE_URL/prod-api/profile/task/not-found.html"
expect_blocked "$BASE_URL/prod-api/oa/workWx/callback"

login_response="$(curl -kfsS -H 'Content-Type: application/json' -d "{\"username\":\"$USERNAME\",\"password\":\"$PASSWORD\",\"code\":\"\",\"uuid\":\"\"}" "$BASE_URL/prod-api/login")"
token="$(printf '%s' "$login_response" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')"
[[ -n "$token" ]] || { echo "登录响应中没有令牌。" >&2; exit 1; }

expect_status 200 "$BASE_URL/prod-api/getInfo" -H "Authorization: Bearer $token"
expect_status 200 "$BASE_URL/prod-api/getRouters" -H "Authorization: Bearer $token"
expect_status 200 "$BASE_URL/prod-api/system/user/profile" -H "Authorization: Bearer $token"
expect_status 404 "$BASE_URL/prod-api/swagger-ui/index.html"
expect_status 404 "$BASE_URL/prod-api/druid/index.html"
expect_status 200 "$HTTPS_URL/welcome"

headers="$(curl -ksSI "$HTTPS_URL/")"
for header in strict-transport-security x-content-type-options x-frame-options content-security-policy; do
  printf '%s' "$headers" | tr '[:upper:]' '[:lower:]' | grep -q "^$header:" || {
    echo "HTTPS 响应缺少安全头：$header" >&2
    exit 1
  }
done

echo "主页、登录、路由、附件直链封禁、HTTPS 跳转和安全响应头验收通过。"
