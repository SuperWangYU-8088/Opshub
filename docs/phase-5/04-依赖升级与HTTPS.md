# 前端依赖升级与 HTTPS

## 1. 高危依赖升级

升级前生产依赖审计：

| 严重级别 | 数量 |
|---|---:|
| Critical | 1 |
| High | 2 |
| Moderate | 4 |
| Low | 4 |

升级版本：

| 包 | 旧版本 | 新版本 | 原风险 |
|---|---:|---:|---|
| `axios` | 0.24.0 | 1.18.1 | 高危 SSRF、原型链和凭据泄露公告 |
| `js-cookie` | 3.0.1 | 3.0.8 | 高危 Cookie 属性注入 |
| `jspdf` | 2.5.x | 4.2.1 | 严重 HTML/PDF 注入和路径问题 |

升级命令：

```powershell
$nodeHome = 'D:\software\01environment\node16\node-v16.20.2-win-x64'
$env:Path = "$nodeHome;$env:Path"
Set-Location E:\files\project\opshub\pmhub-boot\pmhub-ui

& "$nodeHome\npm.cmd" install --save-exact `
  axios@1.18.1 js-cookie@3.0.8 jspdf@4.2.1
& "$nodeHome\npm.cmd" audit --omit=dev
& "$nodeHome\npm.cmd" run build:prod
```

升级后：高危 `0`，严重 `0`，剩余 7 个中低风险项来自 Vue 2、ECharts 4、Quill 1 等旧框架。

## 2. jsPDF 兼容处理

jsPDF 4 依赖使用现代 class fields，旧 Webpack 4 默认不转译 `node_modules`。处理方式：

```javascript
// vue.config.js
transpileDependencies: ['jspdf']
```

导入 UMD 产物：

```javascript
import { jsPDF } from "jspdf/dist/jspdf.umd.min"
```

处理后 Node.js 16 生产构建通过。没有为解决一个库而升级整个 Vue CLI。

## 3. HTTPS 架构

Compose Web 同时监听：

```text
18081 -> Nginx 80
18443 -> Nginx 443
```

启用协议：TLS 1.2、TLS 1.3。

首次启动如果 `deploy/tls` 中没有证书，容器生成 3072 位 RSA 自签名证书。正式环境必须替换为 CA 签发证书：

```bash
install -d -m 700 deploy/tls
install -m 644 fullchain.pem deploy/tls/opshub.crt
install -m 600 privkey.pem deploy/tls/opshub.key
docker compose --env-file .env restart web
```

证书目录被 Git 忽略，只有 `.gitkeep` 进入仓库。

## 4. 安全响应头

Nginx 设置：

- `Strict-Transport-Security`
- `Content-Security-Policy`
- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: SAMEORIGIN`
- `Referrer-Policy`
- `Permissions-Policy`

测试：

```bash
curl -ksSI https://127.0.0.1:18443/
```

## 5. CORS 白名单

后端不再使用：

```java
config.addAllowedOriginPattern("*");
```

改为：

```dotenv
OPSHUB_CORS_ALLOWED_ORIGINS=http://192.168.5.15:18081,https://192.168.5.15:18443
```

多个来源使用英文逗号分隔，必须包含协议和端口。同源请求不依赖 CORS。

## 6. 验收

```text
http://192.168.5.15:18081  = 200
https://192.168.5.15:18443 = 200
HSTS                        = present
CSP                         = present
Swagger                     = 404
Druid                       = 404
```
