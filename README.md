# OpsHub

OpsHub 是面向中小团队的运维协作与变更管理平台，用于统一管理应用、运维工单、变更审批、执行记录、附件文档、角色权限和操作审计。

第一版基于原 PmHub 单体版改造，保留成熟的项目、任务、Flowable、权限、日志和附件能力，把产品主线收敛为一条真实可用的运维闭环：

```text
创建应用
  → 创建运维工单
  → 填写执行步骤和回滚方案
  → 发起变更审批
  → 应用负责人审批
  → 运维负责人审批
  → 执行与验证
  → 流程结束并保留审计记录
```

## 当前完成状态

- 应用管理：我的应用、应用回收站、应用成员和附件。
- 运维工单：我的工单、待我处理、我发起的、已完成。
- 工单类型：发布、变更、巡检、故障。
- 变更审批：生产发布、数据库变更、服务器权限申请。
- 角色：系统管理员、运维负责人、应用负责人、普通成员。
- 运维工作台：我的应用、待处理工单、待办审批、今日计划变更、最近完成工单、最近操作记录。
- 账号安全：登录后可修改当前账号密码。
- 审计与状态：登录审计、操作审计、在线用户、定时任务、服务状态、缓存状态。
- 部署：单体生产部署和四服务 Docker Compose。
- 数据保护：MySQL、Redis、上传目录备份与恢复已实测。

![OpsHub 管理员工作台](docs/phase-4/assets/02-admin-dashboard.png)

## 第一版边界

OpsHub 第一版是“运维流程协作平台”，不是监控或远程执行平台。

当前不加入：

- CMDB 和资产自动采集。
- Prometheus 指标大盘和告警中心。
- SSH、Ansible、Jenkins 自动执行。
- Kubernetes 集群管理。
- AI、知识库和聊天助手。
- SLA、值班排班和成本管理。

原有微服务、架构代码和必要设计资料均保留，但第一版生产使用 `pmhub-boot` 单体版。

## 系统架构

### 单体生产架构

```mermaid
flowchart LR
    U[浏览器] -->|HTTP/HTTPS| N[Nginx]
    N -->|静态文件| V[Vue 2 前端]
    N -->|/prod-api| B[OpsHub 单体后端]
    B --> M[(MySQL)]
    B --> R[(Redis)]
    B --> F[(上传目录)]
    B --> L[(日志目录)]
```

生产服务器示例：

- 入口：`http://192.168.5.15:18080`
- 后端：仅监听 `127.0.0.1:5010`
- Nginx：统一提供前端和 `/prod-api/` 反向代理
- Druid、Swagger 和 API 文档：由 Nginx 返回 404

### Docker Compose 架构

```mermaid
flowchart TD
    WEB[web / nginx:1.25-alpine]
    API[backend / eclipse-temurin:8-jre-jammy]
    DB[(mysql:8.0.32)]
    CACHE[(redis:6.2-alpine)]
    UPLOAD[(upload_data)]
    LOGS[(backend_logs)]

    WEB --> API
    API --> DB
    API --> CACHE
    API --> UPLOAD
    API --> LOGS
```

## 审批流程

### 生产发布

```mermaid
flowchart LR
    A[申请人] --> B[应用负责人]
    B --> C[运维负责人]
    C --> D[发布执行与验证]
    D --> E[完成]
```

### 数据库变更

```mermaid
flowchart LR
    A[申请人] --> B[应用负责人]
    B --> C[数据库负责人]
    C --> D[运维负责人]
    D --> E[执行与验证]
    E --> F[完成]
```

### 服务器权限申请

```mermaid
flowchart LR
    A[申请人] --> B[部门负责人]
    B --> C[运维负责人]
    C --> D[权限开通]
    D --> E[到期回收]
    E --> F[完成]
```

三份 BPMN 文件位于 `deploy/workflows/`。

## 目录结构

```text
opshub/
├── pmhub-boot/                    # 第一版主线：单体后端和 Vue 前端
│   ├── pmhub-admin/               # 应用启动与配置
│   ├── pmhub-common/              # 通用组件
│   ├── pmhub-framework/           # 安全、配置和基础框架
│   ├── pmhub-project/             # 应用和运维工单业务
│   ├── pmhub-workflow/            # Flowable 变更审批
│   ├── pmhub-ui/                  # Vue 2 前端
│   └── sql/                       # 基础 SQL 和 OpsHub 升级 SQL
├── deploy/                        # 第一版容器化交付
│   ├── compose.yaml
│   ├── backend/
│   ├── web/
│   ├── nginx/
│   ├── scripts/
│   └── workflows/
├── docs/
│   ├── phase-1/                   # Node 16、前端构建和菜单收敛
│   ├── deployment/                # 一、二、三阶段服务器部署归档
│   ├── phase-3/                   # 页面截图归档
│   └── phase-4/                   # 第一版闭环与容器化最终归档
├── packages/                      # 已归档的本地安装包
├── pmhub-api/                     # 保留的微服务 API 模块
├── pmhub-auth/                    # 保留的微服务认证模块
├── pmhub-gateway/                 # 保留的网关模块
├── pmhub-modules/                 # 保留的微服务业务模块
└── pmhub-monitor/                 # 保留的监控模块源码
```

## 技术栈

| 层 | 技术 |
|---|---|
| 前端 | Vue 2.6、Vue Router、Vuex、Element UI、Axios |
| 后端 | Java、Spring Boot、Spring Security、MyBatis-Plus |
| 审批 | Flowable |
| 数据库 | MySQL 8.0.32 |
| 缓存 | Redis 6.2 |
| 入口 | Nginx |
| 构建 | Node.js 16、npm 8、Maven 3.6.3 |
| 部署 | systemd 或 Docker Compose |

## 本地构建

### 环境要求

- Node.js `16.20.2`
- npm `8.19.4`
- Maven `3.6.3`
- JDK `17` 可用于本地构建
- MySQL `8.0.x`
- Redis `6.x`

本项目的前端基线不是 Node.js 24。仓库已经归档 Node.js 16 Windows ZIP：

```text
packages/frontend/node-v16.20.2-win-x64.zip
```

### 构建前端

```powershell
$nodeHome = 'D:\software\01environment\node16\node-v16.20.2-win-x64'
Set-Location E:\files\project\opshub\pmhub-boot\pmhub-ui

& "$nodeHome\npm.cmd" ci
& "$nodeHome\npm.cmd" run build:prod
```

### 构建后端

```powershell
Set-Location E:\files\project\opshub\pmhub-boot

& 'D:\software\01environment\maven\apache-maven-3.6.3\bin\mvn.cmd' `
  -DskipTests `
  clean package
```

### 生成 Compose 产物

```powershell
Set-Location E:\files\project\opshub
.\deploy\scripts\build.ps1
```

构建产物位于 `deploy/artifacts/`，该目录内容被 Git 忽略。

## Docker Compose 快速启动

```bash
cd deploy
cp .env.example .env
chmod 600 .env
```

修改 `.env` 中所有 `CHANGE_ME`：

- MySQL 业务密码。
- MySQL root 密码。
- Redis 密码。
- 至少 64 字符的 Token 密钥。

然后执行：

```bash
docker compose --env-file .env config --quiet
./scripts/start.sh
./scripts/health-check.sh http://127.0.0.1:18081
```

停止但保留数据：

```bash
./scripts/stop.sh
```

完整说明见 [deploy/README.md](deploy/README.md)。

## 数据库升级

基础库：

```text
pmhub-boot/sql/pmhub_20240305.sql
```

OpsHub 菜单、字典、角色和流程兼容升级：

```text
pmhub-boot/sql/opshub_phase2.sql
```

执行前必须整库备份。执行后退出并重新登录，以重新加载菜单路由和权限。

## 备份与恢复

```bash
cd deploy
./scripts/backup.sh
RESTORE_CONFIRM=YES ./scripts/restore.sh \
  --database backups/opshub-database-20260724-084900.sql.gz \
  --uploads backups/opshub-uploads-20260724-084900.tar.gz \
  --redis backups/opshub-redis-20260724-084900.tar.gz
```

备份范围：MySQL、Redis、上传目录和 SHA-256 清单。本项目已经真实验证恢复，不只是生成备份文件。

## 账号安全

- 仓库不提供默认明文密码。
- 首次部署必须创建强密码。
- 登录后从右上角“修改密码”或个人中心修改本人密码。
- `.env`、账号清单、Token 和真实密钥不得提交。
- 生产环境关闭 Swagger，并由 Nginx 拦截 Druid 和 API 文档路径。

## 验收结果

2026-07-24 已完成：

- 四类账号登录和菜单范围验收。
- 三套审批流程部署和发起页面验收。
- 两次真实生产发布审批闭环。
- 修改当前账号密码表单验收。
- 18080 生产入口健康检查。
- 18081 隔离 Compose 四服务健康检查。
- MySQL、Redis 和附件备份恢复。

![角色、字典和审批闭环](docs/phase-4/assets/09-database-workflow.png)

## 文档

- [第四阶段总归档](docs/phase-4/README.md)
- [改造差距审计](docs/phase-4/01-改造差距审计.md)
- [菜单、字典和角色升级](docs/phase-4/02-菜单字典角色升级.md)
- [三套流程配置与办理](docs/phase-4/03-三套流程配置与办理.md)
- [Docker Compose 搭建](docs/phase-4/04-DockerCompose搭建.md)
- [安装包与依赖](docs/phase-4/05-安装包与依赖清单.md)
- [完整命令执行记录](docs/phase-4/06-完整命令执行记录.md)
- [备份恢复](docs/phase-4/07-备份恢复手册.md)
- [升级回滚](docs/phase-4/08-升级与回滚手册.md)
- [常见错误排查](docs/phase-4/09-常见错误排查.md)
- [知识点说明](docs/phase-4/10-相关知识点说明.md)
- [最终验收清单](docs/phase-4/11-最终验收清单.md)

## 已知限制

当前后端数据权限仍以原项目成员关系和菜单权限为主，对“当前用户是否属于目标应用”的所有接口校验并不完整。因此第一版适合可信内部团队，不应作为开放式多租户平台。

后续如果继续改 Java，第一优先级是补齐应用、工单、附件和审批详情的对象级鉴权，而不是先增加 CMDB、告警或 Kubernetes。

## 开源协议与来源说明

本仓库在原开源项目基础上进行 OpsHub 定向改造，保留原项目代码结构、必要架构资料和 [LICENSE](LICENSE)。再发布和使用时请继续遵守仓库中的开源许可证及第三方依赖许可证。
