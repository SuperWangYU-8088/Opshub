# OpsHub 单体 Docker Compose 部署

本目录提供第一版可落地的容器部署，只运行 Nginx、OpsHub 单体后端、MySQL 和 Redis。

## 1. 前置条件

- Linux x86_64
- Docker Engine 24 或更高版本
- Docker Compose v2 或兼容版本
- 至少 4 GB 内存
- 至少 20 GB 可用磁盘
- 已准备 `deploy/artifacts/opshub.jar` 和 `deploy/artifacts/web/`

生产服务器验收版本为 Rocky Linux 9.8、Docker 29.6.2、Docker Compose v5.3.1。

## 2. 服务与端口

| 服务 | 容器端口 | 默认宿主机端口 | 暴露范围 |
|---|---:|---:|---|
| Web HTTP | 80 | 18081 | `0.0.0.0` |
| Web HTTPS | 443 | 18443 | `0.0.0.0` |
| Backend | 5010 | 不映射 | Compose 内网 |
| MySQL | 3306 | 13307 | `127.0.0.1` |
| Redis | 6379 | 16381 | `127.0.0.1` |

## 3. 构建产物

Windows：

```powershell
cd E:\files\project\opshub
.\deploy\scripts\build.ps1
```

构建脚本要求 Node.js `16.x`。旧 Webpack 的 OpenSSL 兼容参数已经封装在 `npm run build:prod` 中，校验清单使用 Linux LF 行尾和相对路径。

Linux：

```bash
cd /opt/opshub
./deploy/scripts/build.sh
```

## 4. 环境变量

```bash
cd deploy
cp .env.example .env
chmod 600 .env
```

生成随机值：

```bash
openssl rand -base64 36
openssl rand -base64 36
openssl rand -hex 48
```

替换 `.env` 中所有 `CHANGE_ME`。不要提交 `.env`。

## 5. 启动

```bash
chmod +x scripts/*.sh
docker compose --env-file .env config --quiet
./scripts/start.sh
```

查看状态：

```bash
docker compose --env-file .env ps
docker compose --env-file .env logs --tail=200 backend
```

## 6. 健康检查

```bash
./scripts/health-check.sh
```

Windows 远程检查：

```powershell
.\scripts\health-check.ps1 -BaseUrl 'http://192.168.5.15:18081'
```

检查脚本验证 HTTP `308`、HTTPS 业务页面、TLS 安全响应头、后端健康和 Druid、Swagger `404`。

## 7. 数据库升级

```bash
./scripts/apply-phase2.sh
./scripts/apply-phase5.sh
```

两个脚本依次应用菜单角色升级和第五阶段工单安全升级。执行前先运行备份脚本，执行后重新登录系统。

## 8. 部署审批流程

```bash
export OPSHUB_BASE_URL=http://127.0.0.1:18081
export OPSHUB_ADMIN_USERNAME=admin
read -s -p '管理员密码: ' OPSHUB_ADMIN_PASSWORD
export OPSHUB_ADMIN_PASSWORD

./scripts/seed-workflows.sh
unset OPSHUB_ADMIN_PASSWORD
```

## 9. 备份和恢复

```bash
./scripts/backup.sh
RESTORE_CONFIRM=YES ./scripts/restore.sh \
  --database backups/opshub-database-YYYYMMDD-HHMMSS.sql.gz \
  --uploads backups/opshub-uploads-YYYYMMDD-HHMMSS.tar.gz \
  --redis backups/opshub-redis-YYYYMMDD-HHMMSS.tar.gz
```

备份目录默认为 `deploy/backups/`，保留天数由 `.env` 中 `BACKUP_RETENTION_DAYS` 控制。

## 10. 升级和回滚

```bash
./scripts/upgrade.sh 1.0.1
./scripts/health-check.sh http://127.0.0.1:18081
```

回滚：

```bash
./scripts/rollback.sh 1.0.0
```

升级前必须同时备份数据库和附件。镜像回滚不能自动回滚数据库。

## 11. 停止和清理

停止但保留容器和数据：

```bash
./scripts/stop.sh
```

删除容器和网络但保留卷：

```bash
docker compose --env-file .env down
```

清理旧镜像和过期备份：

```bash
./scripts/cleanup.sh
```

不要在生产环境执行 `docker compose down -v`，它会删除 MySQL、Redis、上传文件和日志卷。

## 12. 安全要求

- MySQL 和 Redis 端口只监听 127.0.0.1。
- 后端不映射宿主机端口，只允许 Web 容器访问。
- 后端以非 root 用户 `opshub` 运行。
- Nginx 关闭版本显示并拦截开发管理端点。
- 所有密码和 Token 只放 `.env`，权限 600。
- 定期将备份复制到另一台主机或对象存储。

## 13. 详细文档

- [Docker Compose 搭建](../docs/phase-4/04-DockerCompose搭建.md)
- [备份恢复](../docs/phase-4/07-备份恢复手册.md)
- [升级与回滚](../docs/phase-4/08-升级与回滚手册.md)
- [常见错误排查](../docs/phase-4/09-常见错误排查.md)
- [第五阶段安全闭环总归档](../docs/phase-5/README.md)
- [第六阶段生产安全与公开主页总归档](../docs/phase-6/README.md)
- [主机 Nginx 与 HTTPS 部署](../docs/phase-6/03-生产配置与HTTPS部署.md)

## 14. 自动化验收

```bash
./tests/source-regression.sh

export OPSHUB_HTTP_URL=http://127.0.0.1:18081
export OPSHUB_HTTPS_URL=https://127.0.0.1:18443
export OPSHUB_BASE_URL=https://127.0.0.1:18443
export OPSHUB_ACCEPTANCE_USERNAME=admin
read -s -p '验收账号密码: ' OPSHUB_ACCEPTANCE_PASSWORD
export OPSHUB_ACCEPTANCE_PASSWORD
./tests/api-acceptance.sh
unset OPSHUB_ACCEPTANCE_PASSWORD

./tests/backup-restore-acceptance.sh
```

验收账号必须来自服务器受限凭据文件或临时环境变量，禁止写入脚本和仓库。
