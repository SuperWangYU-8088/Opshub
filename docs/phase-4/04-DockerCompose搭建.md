# Docker Compose 搭建手册

## 1. 交付架构

```mermaid
flowchart LR
    U[浏览器] -->|18081| N[Nginx Web]
    N -->|/prod-api| B[OpsHub 单体后端 5010]
    B --> M[(MySQL 8.0.32)]
    B --> R[(Redis 6.2)]
    B --> F[(上传文件卷)]
    B --> L[(日志卷)]
```

Compose 只包含 `web`、`backend`、`mysql`、`redis`，没有 Nacos、Gateway、Seata、CMDB、告警和 Kubernetes。

## 2. 目录

```text
deploy/
├── compose.yaml
├── .env.example
├── backend/Dockerfile
├── web/Dockerfile
├── nginx/opshub.conf
├── workflows/
├── scripts/
├── artifacts/        # 本地构建产物，Git 忽略
└── backups/          # 本地备份，Git 忽略
```

## 3. 准备环境变量

```bash
cd /opt/opshub/deploy
cp .env.example .env
chmod 600 .env

openssl rand -base64 36
openssl rand -base64 36
openssl rand -hex 48

vi .env
```

必须替换：

- `MYSQL_PASSWORD`
- `MYSQL_ROOT_PASSWORD`
- `REDIS_PASSWORD`
- `OPSHUB_TOKEN_SECRET`

`.env` 不得提交仓库。

## 4. 准备构建产物

Windows：

```powershell
cd E:\files\project\opshub
.\deploy\scripts\build.ps1
```

Linux：

```bash
cd /opt/opshub
./deploy/scripts/build.sh
```

最终必须存在：

```text
deploy/artifacts/opshub.jar
deploy/artifacts/web/index.html
```

## 5. 配置检查

```bash
docker compose --env-file .env config --quiet
docker compose --env-file .env config > /tmp/opshub-compose-rendered.yaml
```

第二条命令输出可能包含展开后的敏感配置，只能保存在受控临时目录，使用完立即删除。

## 6. 启动

```bash
chmod +x scripts/*.sh
./scripts/start.sh
```

等价的原生命令：

```bash
docker compose --env-file .env build
docker compose --env-file .env up -d
docker compose --env-file .env ps
```

MySQL 首次启动会依次导入基础 SQL 和 OpsHub 第二阶段 SQL。已有数据卷不会重复执行初始化脚本。

## 7. 健康检查

```bash
./scripts/health-check.sh http://127.0.0.1:18081
```

检查内容：

- 四个容器均为运行状态。
- MySQL、Redis、后端和 Web 均为 healthy。
- 首页返回 200。
- Druid、Swagger 和 API 文档返回 404。
- 后端验证码接口可用。

## 8. 持久化卷

| 卷 | 内容 | 是否必须备份 |
|---|---|---|
| `mysql_data` | 业务和 Flowable 数据 | 是 |
| `redis_data` | Token、缓存和 AOF | 是 |
| `upload_data` | 附件和头像 | 是 |
| `backend_logs` | 后端日志 | 建议按保留周期归档 |

停止服务但保留数据：

```bash
docker compose --env-file .env stop
```

删除容器但保留数据卷：

```bash
docker compose --env-file .env down
```

不要执行 `down -v`，除非已经完成备份并明确要删除全部数据。

## 9. 本次服务器结果

隔离部署目录：

```text
/opt/opshub-compose-phase4-20260724-083538/deploy
```

访问地址：`http://192.168.5.15:18081`。四个服务均已通过健康检查，且没有中断现有 18080 生产入口。
