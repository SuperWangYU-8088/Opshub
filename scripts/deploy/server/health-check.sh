#!/usr/bin/env bash
set -Eeuo pipefail

readonly BASE_URL="${1:-http://127.0.0.1:18080}"

systemctl is-active --quiet opshub
docker inspect --format '{{.State.Health.Status}}' opshub-redis | grep -qx healthy
curl --fail --silent --show-error "${BASE_URL}/" >/dev/null
curl --fail --silent --show-error "${BASE_URL}/prod-api/captchaImage" | grep -q '"code":200'

printf 'OpsHub health check passed: %s\n' "${BASE_URL}"
