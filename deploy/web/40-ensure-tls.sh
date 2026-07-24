#!/bin/sh
set -eu

TLS_DIR=/etc/nginx/tls
CERT_FILE="$TLS_DIR/opshub.crt"
KEY_FILE="$TLS_DIR/opshub.key"

mkdir -p "$TLS_DIR"
if [ ! -s "$CERT_FILE" ] || [ ! -s "$KEY_FILE" ]; then
  hostname="${OPSHUB_TLS_HOSTNAME:-localhost}"
  case "$hostname" in
    *[!0-9.]* ) subject_alt_name="DNS:$hostname,DNS:localhost,IP:127.0.0.1" ;;
    * ) subject_alt_name="IP:$hostname,DNS:localhost,IP:127.0.0.1" ;;
  esac
  openssl req -x509 -nodes -newkey rsa:3072 -sha256 -days "${OPSHUB_TLS_DAYS:-365}" \
    -subj "/CN=$hostname/O=OpsHub" \
    -addext "subjectAltName=$subject_alt_name" \
    -keyout "$KEY_FILE" -out "$CERT_FILE"
  chmod 600 "$KEY_FILE"
  echo "已生成 OpsHub 自签名 HTTPS 证书；生产环境请替换为受信任证书。"
fi
