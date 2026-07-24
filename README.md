# OpsHub

OpsHub 是面向中小团队的运维协作与变更管理平台。当前版本专注于应用、运维工单、变更审批、执行验证、附件和审计记录，生产主线使用 `pmhub-boot` 单体版。系统同时提供登录前公开主页和登录后运维工作台，不再只是一个后台管理界面。

## 当前业务闭环

```text
创建应用
  -> 创建运维工单并填写风险、影响、验证和回滚方案
  -> 发起变更审批
  -> 应用负责人和运维负责人审批
  -> 运维人员执行
  -> 业务负责人验证
  -> 工单关闭或进入回滚
  -> 保留流程、附件和操作记录
```

当前版本不把没有真实数据来源的能力包装成产品功能。保留的微服务代码和架构资料没有删除，但不属于第一版生产部署路径。

## 已实现能力

| 领域 | 当前实现 |
|---|---|
| 应用管理 | 应用、运行环境、成员、负责人和文档附件 |
| 运维工单 | 发布、变更、巡检、故障四类工单和执行步骤 |
| 结构化字段 | 工单编号、类型、风险、影响范围、验证方案、回滚方案和计划窗口 |
| 变更审批 | Flowable 流程、审批、拒绝、撤回、业务键关联和审批记录 |
| 生命周期 | 草稿、审批中、待执行、执行中、待验证、待回滚、已回滚、已关闭 |
| 权限 | 菜单权限以及应用、工单、附件对象级鉴权 |
| 附件 | 授权上传、下载、批量流式 ZIP 下载和操作记录 |
| 账号 | 登录、角色授权、当前账号修改密码 |
| 审计 | 应用动态、工单处理记录、登录日志和操作日志 |
| 交付 | Docker Compose、HTTP/HTTPS、备份恢复、升级回滚和自动化验收 |
| 公开门户 | `/welcome` 产品主页、登录入口、真实闭环说明和手机布局 |
| 生产安全 | 独立 prod 配置、附件直链封禁、密码策略、会话失效和安全响应头 |

## 状态机

```mermaid
stateDiagram-v2
    [*] --> DRAFT: 创建需审批工单
    DRAFT --> APPROVING: 发起审批
    APPROVING --> READY_TO_EXECUTE: 审批通过
    APPROVING --> DRAFT: 拒绝或撤回
    READY_TO_EXECUTE --> EXECUTING: 开始执行
    EXECUTING --> PENDING_VERIFY: 提交验证
    PENDING_VERIFY --> CLOSED: 负责人验证通过
    EXECUTING --> ROLLBACK_REQUIRED: 要求回滚
    PENDING_VERIFY --> ROLLBACK_REQUIRED: 验证失败
    ROLLBACK_REQUIRED --> ROLLED_BACK: 完成回滚
    ROLLED_BACK --> CLOSED: 确认关闭
```

审批通过只允许工单进入“待执行”，不会直接把工单标记为完成。流程实例使用工单 ID 作为 Flowable `businessKey`，业务表继续保存流程实例关联。

## 权限边界

系统在菜单权限之外增加了对象级校验：

- 应用成员只能读取自己参与的应用。
- 工单创建人、执行成员、应用负责人和运维负责人按职责访问工单。
- 附件权限继承所属应用或工单，不允许只凭文件 ID 下载。
- 应用负责人或运维负责人负责最终验证关闭，创建人不能自行验收。
- 运维负责人和系统管理员可以处理全局运维对象。
- 所有匿名 Java 业务入口已经清除，文件下载需要登录和权限。

OpsHub 面向可信内部团队，不是多租户 SaaS。部署到公网前仍需配合防火墙、可信证书、强密码和外部备份。

## 部署架构

```mermaid
flowchart LR
    USER[浏览器] -->|HTTP 或 HTTPS| WEB[Nginx]
    WEB -->|静态页面| UI[OpsHub Web]
    WEB -->|/prod-api| API[OpsHub 单体后端]
    API --> DB[(MySQL 8)]
    API --> CACHE[(Redis 6)]
    API --> FILES[(附件存储)]
    API --> LOGS[(日志存储)]
```

MySQL 和 Redis 只绑定宿主机回环地址，后端端口不暴露到宿主机，统一由 Nginx 提供入口。

## 技术栈

| 层 | 技术 |
|---|---|
| 前端 | Vue 2.6、Vue Router、Vuex、Element UI |
| 后端 | Java 8、Spring Boot、Spring Security、MyBatis-Plus |
| 审批 | Flowable |
| 数据 | MySQL 8.0.32、Redis 6.2 |
| 入口 | Nginx、TLS 1.2/1.3 |
| 构建 | Node.js 16.20.2、npm 8.19.4、Maven 3.6.3 |
| 部署 | Docker Compose |

内部 Java 包名和 Maven 坐标暂时保留，避免第一阶段进行大范围后端重命名。

## 仓库结构

```text
opshub/
├── pmhub-boot/                 # 第一版生产主线
│   ├── pmhub-admin/            # 启动、控制器、配置和自动化测试
│   ├── pmhub-common/           # 通用模型和工单状态枚举
│   ├── pmhub-framework/        # 安全、CORS 和基础框架
│   ├── pmhub-project/          # 应用、工单、附件和对象鉴权
│   ├── pmhub-workflow/         # Flowable 审批与实例绑定
│   ├── pmhub-ui/               # Vue 单体前端
│   └── sql/                    # 基础库及阶段升级 SQL
├── deploy/                     # Compose、Nginx、TLS 和运维脚本
├── docs/                       # 阶段文档、命令记录、排错和截图
├── packages/                   # 当前阶段离线安装包
├── pmhub-api/                  # 保留的微服务代码
├── pmhub-auth/
├── pmhub-gateway/
├── pmhub-modules/
└── pmhub-monitor/
```

## 本地构建

### 前端

必须使用 Node.js 16，不能直接使用机器上的 Node.js 24。

```powershell
$nodeHome = 'D:\software\01environment\node16\node-v16.20.2-win-x64'
$env:Path = "$nodeHome;$env:Path"
Set-Location E:\files\project\opshub\pmhub-boot\pmhub-ui

& "$nodeHome\npm.cmd" ci
& "$nodeHome\npm.cmd" run build:prod
& "$nodeHome\npm.cmd" audit --omit=dev
```

生产构建命令已经封装旧 Webpack 所需的 OpenSSL 兼容参数，不要改用全局 Node.js 24，也不要把兼容参数写进 `NODE_OPTIONS`。

仓库中的 Node.js 16 离线包：

```text
packages/frontend/node-v16.20.2-win-x64.zip
```

### 后端和单元测试

```powershell
$maven = 'D:\software\01environment\maven\apache-maven-3.6.3\bin\mvn.cmd'
Set-Location E:\files\project\opshub\pmhub-boot

& $maven clean package '-DskipTests=false'
```

当前确定性测试覆盖对象级鉴权、工单状态机和密码策略，结果为 14 项、失败 0、错误 0、跳过 1。

### 生成部署产物

```powershell
Set-Location E:\files\project\opshub
.\deploy\scripts\build.ps1
```

生成的 JAR 和 Web 文件位于 `deploy/artifacts/`，不提交到 Git。

## Compose 启动

```bash
cd /opt/opshub/deploy
cp .env.example .env
chmod 600 .env
```

至少修改以下变量：

- `MYSQL_PASSWORD` 和 `MYSQL_ROOT_PASSWORD`
- `REDIS_PASSWORD`
- `OPSHUB_TOKEN_SECRET`
- `OPSHUB_CORS_ALLOWED_ORIGINS`
- `OPSHUB_TLS_HOSTNAME`

启动并检查：

```bash
docker compose --env-file .env config --quiet
./scripts/start.sh
./scripts/health-check.sh
```

默认入口：

- HTTP：`http://服务器地址:18081`
- HTTPS：`https://服务器地址:18443`

首次启动会生成自签名证书。正式环境应把 `deploy/tls/opshub.crt` 和 `deploy/tls/opshub.key` 替换为受信任证书，私钥权限设为 `600`，证书和私钥不会进入仓库。

Compose 入口的 HTTP 只负责返回 `308` 跳转，业务健康检查在 HTTPS 上执行。

## 当前正式环境

第六阶段已经部署到 `192.168.5.15`：

- HTTP：`http://192.168.5.15:18080`
- HTTPS：`https://192.168.5.15/`
- 公开主页：`/welcome`
- 登录页：`/login`
- 当前发布：`/opt/opshub/releases/20260724-135742-phase6.2`
- 生产备份：`/opt/opshub/backups/phase6-20260724-132455`

当前 HTTPS 使用带 IP SAN 的自签名证书。由于证书尚未被客户端默认信任，`18080` 暂时保留正常访问，不强制跳转到 `443`；获得域名或内部 CA 证书后再启用正式强制 HTTPS。

## 数据库升级

全新安装按顺序自动加载：

```text
pmhub-boot/sql/pmhub_20240305.sql
pmhub-boot/sql/opshub_phase2.sql
pmhub-boot/sql/opshub_phase5.sql
```

已有环境必须先备份，再执行第五阶段升级：

```bash
cd /opt/opshub/deploy
./scripts/backup.sh
./scripts/apply-phase5.sh
```

`opshub_phase5.sql` 可重复执行，会迁移原工单状态、补齐工单编号和结构化字段。回滚脚本为 `pmhub-boot/sql/opshub_phase5_rollback.sql`。

## 备份与恢复

```bash
cd /opt/opshub/deploy
./scripts/backup.sh

RESTORE_CONFIRM=YES ./scripts/restore.sh \
  --database backups/opshub-database-YYYYMMDD-HHMMSS.sql.gz \
  --uploads backups/opshub-uploads-YYYYMMDD-HHMMSS.tar.gz \
  --redis backups/opshub-redis-YYYYMMDD-HHMMSS.tar.gz
```

备份包含 MySQL、Redis、附件和相对路径 SHA-256 清单。恢复前会自动再做一次当前数据备份，并先导入临时数据库验证；恢复失败时后端保持停止，避免在不完整数据上继续写入。

可通过 `OPSHUB_BACKUP_SYNC_TARGET` 把备份同步到另一台主机。生产备份必须至少保留一份异机副本。

## 自动化验收

源码安全回归：

```bash
./deploy/tests/source-regression.sh
```

部署验收：

```bash
export OPSHUB_HTTP_URL=http://127.0.0.1:18081
export OPSHUB_HTTPS_URL=https://127.0.0.1:18443
export OPSHUB_BASE_URL=https://127.0.0.1:18443
export OPSHUB_ACCEPTANCE_USERNAME=admin
read -s -p '验收账号密码: ' OPSHUB_ACCEPTANCE_PASSWORD
export OPSHUB_ACCEPTANCE_PASSWORD

./deploy/tests/run-all.sh
unset OPSHUB_ACCEPTANCE_PASSWORD
```

验收脚本检查登录、用户信息、菜单路由、匿名下载封禁、缓存清理封禁、Swagger/Druid 隐藏、HTTPS 和安全响应头。

## 安全基线

- 仓库不保存任何账号明文密码、真实 Token 或 TLS 私钥。
- 登录密码只保存在服务器 `/root/opshub-credentials.txt`，权限必须为 `600`。
- CORS 只允许 `.env` 中明确列出的来源。
- Nginx 设置 HSTS、CSP、`nosniff`、同源框架和 Referrer Policy。
- Swagger、Druid 和 API 文档入口由生产 Nginx 返回 `404`。
- `/profile/**` 不再匿名映射项目和工单附件，下载必须经过对象级鉴权。
- HTML/HTM 不在上传白名单中，文件重命名会校验规范化路径。
- 修改密码由后端执行强度校验，成功后注销该用户所有会话。
- 正式后端固定使用 `prod` Profile，Flowable 不自动修改生产表结构。
- MySQL、Redis、附件和日志均使用持久卷。
- `docker compose down -v` 会删除数据卷，生产环境禁止执行。

## 依赖安全

本阶段已升级并锁定：

- `axios 1.18.1`
- `js-cookie 3.0.8`
- `jspdf 4.2.1`
- 已删除用于保存可逆登录密码的 `jsencrypt`

生产依赖审计已清除高危和严重项。Vue 2、ECharts 4 和 Quill 1 仍有中低风险公告，涉及框架级升级，后续应独立立项并做完整页面回归，不能使用强制审计修复直接覆盖锁文件。

## 文档

- [第六阶段生产安全与公开主页总归档](docs/phase-6/README.md)
- [第六阶段安全加固与代码说明](docs/phase-6/01-安全加固与代码说明.md)
- [第六阶段生产配置与 HTTPS 部署](docs/phase-6/03-生产配置与HTTPS部署.md)
- [第六阶段备份恢复与回滚](docs/phase-6/04-备份恢复与回滚.md)
- [第六阶段完整命令执行记录](docs/phase-6/06-完整命令执行记录.md)
- [第六阶段常见错误排查](docs/phase-6/07-常见错误排查.md)

- [第五阶段总归档](docs/phase-5/README.md)
- [安全与对象级鉴权](docs/phase-5/01-安全入口与对象级鉴权.md)
- [工单状态机与审批绑定](docs/phase-5/02-工单状态机与审批实例.md)
- [备份恢复与升级回滚](docs/phase-5/03-备份恢复与升级回滚.md)
- [依赖升级与 HTTPS](docs/phase-5/04-依赖升级与HTTPS.md)
- [自动化验收与部署记录](docs/phase-5/05-自动化验收与部署记录.md)
- [结构化字段与数据库升级](docs/phase-5/06-结构化工单字段.md)
- [常见错误排查](docs/phase-5/07-常见错误排查.md)
- [安装包、依赖与知识点](docs/phase-5/08-安装包依赖与知识点.md)
- [完整命令记录](docs/phase-5/09-完整命令执行记录.md)

历史阶段文档继续保留在 `docs/phase-1`、`docs/deployment`、`docs/phase-3` 和 `docs/phase-4`，用于追溯改造过程和原有截图。

## 仓库

- GitHub：<https://github.com/SuperWangYU-8088/Opshub>
- Gitee：<https://gitee.com/wang-yudddd/opshub>

## 许可证

本仓库保留原有源码结构、架构资料和 [LICENSE](LICENSE)。使用、修改和再发布时应继续遵守仓库许可证及第三方依赖许可证。
