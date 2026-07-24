# 生产配置与 HTTPS 部署

## 1. 正式架构

```mermaid
flowchart LR
    U[浏览器] -->|HTTP 18080| N[Nginx]
    U -->|HTTPS 443| N
    N -->|静态文件| W[/opt/opshub/current/web]
    N -->|/prod-api| A[systemd OpsHub 127.0.0.1:5010]
    A --> M[(MySQL)]
    A --> R[(Redis)]
    A --> F[(共享附件目录)]
```

后端只监听 `127.0.0.1:5010`，外部只能经过 Nginx。`443` 使用 TLS 1.2/1.3；`18080` 在自签名证书阶段继续保留。

## 2. 生产 Profile

新增 `application-prod.yml`：

- 数据库和 Redis 全部由环境变量提供。
- Druid Web 统计和管理页面关闭。
- Swagger 默认关闭。
- DevTools 热重启关闭。
- Flowable `database-schema-update=false`。
- 上传和日志目录外置。
- 未配置企业微信机器人时不发送启动/停止通知。

正式环境文件增加：

```bash
SPRING_PROFILES_ACTIVE=prod
SPRING_DEVTOOLS_RESTART_ENABLED=false
OPSHUB_SWAGGER_ENABLED=false
OPSHUB_FLOWABLE_SCHEMA_UPDATE=false
```

环境文件必须为 `600`，不要执行 `cat` 后复制到聊天、工单或 Git。

## 3. TLS 证书

本阶段自签名证书命令：

```bash
install -d -m 0750 -o root -g nginx /opt/opshub/shared/tls

openssl req -x509 -nodes -newkey rsa:3072 -sha256 -days 825 \
  -keyout /opt/opshub/shared/tls/opshub.key \
  -out /opt/opshub/shared/tls/opshub.crt \
  -subj '/CN=192.168.5.15/O=OpsHub' \
  -addext 'subjectAltName=IP:192.168.5.15'

chown root:nginx /opt/opshub/shared/tls/opshub.*
chmod 0640 /opt/opshub/shared/tls/opshub.key
chmod 0644 /opt/opshub/shared/tls/opshub.crt
```

验证 IP SAN：

```bash
openssl x509 -in /opt/opshub/shared/tls/opshub.crt \
  -noout -subject -dates -ext subjectAltName
```

生产结果：证书 SAN 为 `IP Address:192.168.5.15`，有效期至 2028-10-26。

## 4. Nginx

仓库示例：

```text
deploy/nginx/opshub-host.conf.example
```

配置包含：

- `listen 18080` 和 `listen 443 ssl`。
- HTTP 响应不发送 HSTS，HTTPS 响应发送 HSTS。
- CSP、`nosniff`、同源框架、Referrer Policy 和 Permissions Policy。
- Swagger、Druid、OA、SSO 和附件静态路径返回 `404`。
- `/prod-api/` 代理到 `127.0.0.1:5010`。
- Vue History 路由回退到 `index.html`。

安装：

```bash
install -m 0644 deploy/nginx/opshub-host.conf.example \
  /etc/nginx/conf.d/opshub.conf
nginx -t
systemctl reload nginx
firewall-cmd --permanent --add-service=https
firewall-cmd --reload
```

## 5. 发布目录

```text
/opt/opshub/releases/20260724-135742-phase6.2
├── opshub.jar
├── SHA256SUMS
├── web/
└── workflows/
```

发布包先在新目录解压并执行 `sha256sum -c SHA256SUMS`，通过后再原子切换：

```bash
ln -sfn "$RELEASE_DIR" /opt/opshub/current.next
mv -Tf /opt/opshub/current.next /opt/opshub/current
```

前端手机修复只替换静态产物，后端 JAR 哈希未变化，因此第二次切换不重启 Java。

## 6. 验收

```bash
curl -fsS http://127.0.0.1:18080/ >/dev/null
curl -kfsS https://127.0.0.1/ >/dev/null
curl -fsS http://127.0.0.1:5010/captchaImage >/dev/null
nginx -t
systemctl is-active opshub.service
```

安全头：

```bash
curl -ksSI https://127.0.0.1/
curl -sSI http://127.0.0.1:18080/
```

HTTPS 必须包含 HSTS；HTTP 不应包含 HSTS。

## 7. 可信证书后的改动

获得域名或内部 CA 证书后：

1. 替换证书和私钥，不改变仓库配置路径。
2. 将 HTTP `18080` 独立为跳转 Server。
3. 使用 `308` 跳转到正式 HTTPS 域名。
4. 更新 `OPSHUB_CORS_ALLOWED_ORIGINS`。
5. 验证证书链、域名、续期和浏览器信任。
