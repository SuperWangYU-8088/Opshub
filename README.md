# OpsHub

OpsHub 是面向中小团队的运维协作与变更管理平台。系统以应用为管理对象，以运维工单承载发布、变更、巡检和故障处理，通过审批、执行、验证、关闭和审计形成完整的运维工作闭环。

当前版本采用低侵入改造方式：保留现有 Java 接口、数据库表、模块目录和架构代码，优先完成菜单收敛、业务文案、工单模板、真实工作台、安全配置、单体部署与验收归档。第一版不扩建 CMDB、告警中心、Kubernetes 管理或自动发布平台。

## 1. 当前状态

| 项目 | 状态 | 说明 |
|---|---|---|
| 品牌与登录页 | 已完成 | 名称、Logo、标题、背景和版权均为 OpsHub |
| 运维菜单 | 已完成 | 主菜单收敛为应用、工单、审批、文档、审计、权限和设置 |
| 应用与工单文案 | 已完成 | 用户可见的项目、任务、阶段、评论等名称已转换为运维语义 |
| 四种工单模板 | 已完成 | 发布、变更、巡检、故障共用现有任务模型，不增加数据库字段 |
| 运维工作台 | 已完成 | 仅展示六类现有接口可提供的真实数据 |
| 当前账号改密 | 已完成 | 登录后可从右上角直接进入本人密码修改页 |
| 单体生产部署 | 已完成 | Nginx、单体后端、MySQL、Redis 已在验收服务器运行 |
| 三套标准审批 | 待配置业务模型 | Flowable 能力已保留，下一阶段只配置生产发布、数据库变更、服务器权限申请 |
| 四类角色 | 部分完成 | 已有管理员、审批人和普通成员验收账号，应用负责人角色将在项目级数据权限修复时补齐 |
| 项目级数据权限 | 待少量 Java 改造 | 当前适合内部可信团队使用，不作为开放式多租户平台 |

已部署环境：

- 访问地址：`http://192.168.5.15:18080`
- 当前发布目录：`/opt/opshub/releases/20260723-231159`
- 前端发布包 SHA-256：`e05605e602391cb22592828cdeb93e4321a8fb9d7a5c4901e2d736bec60d93e0`
- 后端服务：`opshub.service`
- Redis 容器：`opshub-redis`
- 完整部署归档：[docs/deployment/README.md](docs/deployment/README.md)

## 2. 唯一业务闭环

第一版只围绕下面一条主线建设，不并行扩展其他运维平台能力：

```mermaid
flowchart LR
    A["创建应用"] --> B["创建运维工单"]
    B --> C["填写执行步骤和回滚方案"]
    C --> D["发起变更审批"]
    D --> E{"审批结果"}
    E -->|"退回或拒绝"| C
    E -->|"通过"| F["运维人员执行"]
    F --> G["业务负责人验证"]
    G --> H{"验证结果"}
    H -->|"未通过"| F
    H -->|"通过"| I["关闭工单"]
    I --> J["保留操作与审批记录"]
```

闭环中的每一步都必须留下可查询的数据：

1. 应用记录负责人、成员、运行环境和相关文档。
2. 工单记录类型、执行人、计划时间、处理进度和详细方案。
3. 变更审批记录申请人、审批节点、意见、退回、拒绝和完成状态。
4. 执行过程通过执行步骤、附件和处理记录持续更新。
5. 验证完成后关闭工单，操作日志和应用动态继续保留。

## 3. 第一版功能边界

第一版只提供以下能力：

- 应用及应用成员管理。
- 发布、变更、巡检、故障四类运维工单。
- 工单执行步骤、处理记录和附件。
- 生产发布、数据库变更、服务器权限申请审批。
- 用户、角色、菜单和基础权限管理。
- 登录审计、操作审计和应用动态。
- 单体部署、健康检查、备份、升级和回滚。
- 当前登录账号修改本人密码。

第一版明确不建设：

- CMDB 和自动资产发现。
- 主机、容器、数据库指标采集。
- 告警中心和告警聚合。
- Kubernetes 集群管理。
- SSH、Ansible 或远程命令执行。
- 自动构建和自动发布流水线。
- AI 助手、值班排班和复杂报表。

这些能力只有在运维工单闭环稳定、项目级数据权限完善后才评估是否接入。

## 4. 最终菜单

| 顺序 | 菜单 | 用途 |
|---:|---|---|
| 1 | 运维工作台 | 查看当前账号的应用、工单、审批、计划和操作记录 |
| 2 | 应用管理 | 维护应用、负责人、成员、运行环境和基础资料 |
| 3 | 运维工单 | 创建和处理发布、变更、巡检、故障工单 |
| 4 | 变更审批 | 发起申请、处理待办、查看已办和维护审批模型 |
| 5 | 文档与附件 | 按应用维护 SOP、部署手册、回滚方案和执行附件 |
| 6 | 审计中心 | 查询登录日志和系统操作日志 |
| 7 | 用户与权限 | 管理用户、角色、团队和岗位 |
| 8 | 系统设置 | 管理菜单、字典、参数和通知 |

以下入口只隐藏和停用，不删除源码或菜单数据：

- 代码生成器。
- 表单构建器。
- Swagger 页面。
- 开发工具。
- 不使用的 OA、采购、物料和库存页面。
- 微服务监控入口。

菜单升级脚本：

```text
pmhub-boot/sql/opshub_menu_phase1.sql
pmhub-boot/sql/opshub_menu_phase1_rollback.sql
```

## 5. 业务对象映射

内部接口、Java 类名和数据库表仍保留原名称，对用户展示的业务名称按下表转换：

| 内部对象 | OpsHub 页面名称 | 运维含义 |
|---|---|---|
| 项目 | 应用 | 应用、系统或内部运维项目 |
| 项目阶段 | 运行环境 | 开发、测试、预发、生产、已下线 |
| 项目成员 | 应用成员 | 应用负责人、开发、测试和运维人员 |
| 任务 | 运维工单 | 发布、变更、巡检或故障处理记录 |
| 子任务 | 执行步骤 | 可以单独分派和完成的操作步骤 |
| 任务评论 | 处理记录 | 执行说明、验证结果和协作沟通 |
| 项目文件 | 文档与附件 | SOP、部署手册、回滚方案和执行附件 |
| 工作流 | 变更审批 | 生产操作和权限申请的审核过程 |
| 项目动态 | 应用动态 | 应用和工单的操作轨迹 |

这种方式可以先完成业务转型，同时避免批量修改 Java 包名、接口路径、表名和历史数据。

## 6. 四种运维工单

发布、变更、巡检和故障不是四个独立模块。新建工单时选择类型，页面把对应模板写入现有描述字段，保存、查询、审批和附件接口全部继续复用。

### 6.1 发布工单

```text
工单类型：发布工单
发布版本：
发布环境：
变更内容：
影响范围：
执行步骤：
验证方法：
回滚方案：
```

### 6.2 变更工单

```text
工单类型：变更工单
变更对象：
变更原因：
影响范围：
风险说明：
执行步骤：
验证方法：
回滚方案：
```

### 6.3 巡检工单

```text
工单类型：巡检工单
巡检范围：
检查项目：
异常情况：
处理建议：
巡检结论：
```

### 6.4 故障工单

```text
工单类型：故障工单
故障现象：
影响范围：
发现时间：
恢复时间：
处理过程：
根本原因：
后续措施：
```

工单类型暂不增加数据库字段。需要统计类型时，可以先按描述首行筛选；确认业务稳定后再增加独立字段和索引。

## 7. 三套标准审批

第一版只维护三套流程，避免流程数量失控。

### 7.1 生产发布

```text
申请人 -> 应用负责人 -> 运维负责人 -> 执行
```

### 7.2 数据库变更

```text
申请人 -> 应用负责人 -> 数据库负责人 -> 运维负责人 -> 执行
```

### 7.3 服务器权限申请

```text
申请人 -> 部门负责人 -> 运维负责人 -> 开通 -> 到期回收
```

每套流程必须验证发起、通过、退回、拒绝、撤回和完成。未经完整验收的流程不进入生产菜单。

## 8. 角色与权限

目标角色固定为四类：

| 角色 | 权限范围 |
|---|---|
| 系统管理员 | 管理全部用户、角色、菜单、字典、配置和业务数据 |
| 运维负责人 | 查看全部应用和工单，负责生产审批和运维执行管理 |
| 应用负责人 | 管理本人负责的应用，审批本应用的发布和变更 |
| 普通成员 | 查看参与的应用，创建和处理自己的工单 |

当前代码的权限模型以菜单和接口权限为主，对“当前用户是否属于目标应用”的检查不完整。因此：

- 当前版本只建议在内部可信团队使用。
- 不能直接作为开放式多租户平台。
- 下一次少量 Java 改造的最高优先级是项目级数据权限。
- 应用负责人角色必须与项目级数据权限一起完成，不能只新增角色名称后宣称隔离生效。

## 9. 运维工作台

首页固定展示六项，不展示没有采集来源的监控数字：

1. 我的应用。
2. 待处理工单。
3. 待办审批。
4. 今日计划变更。
5. 最近完成工单。
6. 最近操作记录。

数据来自现有应用、工单、Flowable 和应用动态接口。账号没有审批权限时，待办审批显示权限状态，不发起无权限请求。

![六项运维工作台](docs/phase-3/assets/11-ops-dashboard-six-sections.png)

## 10. 当前账号修改密码

所有登录用户都可以修改自己的密码，不需要系统管理员权限：

1. 登录 OpsHub。
2. 打开右上角账号菜单。
3. 选择“修改密码”。
4. 输入旧密码、新密码和确认密码。
5. 保存成功后表单自动清空。

新密码长度为 6 到 20 个字符，不能与旧密码相同，两次输入必须一致。该入口只修改当前登录账号，不能修改其他用户。

![当前账号修改密码](docs/phase-3/assets/09-current-password.png)

## 11. 技术架构

### 11.1 第一版单体架构

```mermaid
flowchart LR
    U["浏览器"] --> N["Nginx"]
    N -->|"静态资源"| V["Vue 2 前端"]
    N -->|"/prod-api"| J["Spring Boot 单体后端"]
    J --> M["MySQL / opshub"]
    J --> R["Redis"]
    J --> F["上传文件目录"]
    J --> W["Flowable"]
    J --> Q["Quartz"]
```

第一版只运行 Nginx、单体后端、MySQL 和 Redis。它更容易部署、备份、监控、定位故障和回滚。

### 11.2 保留的微服务架构代码

```mermaid
flowchart LR
    U["Vue 前端"] --> G["Gateway :6880"]
    G --> A["Auth :6800"]
    G --> S["System :6801"]
    G --> P["Project :6806"]
    G --> W["Workflow :6808"]
    G --> J["Job :6803"]
    G --> C["Generator :6802"]
    M["Monitor :6888"] --> G
    G --> N["Nacos / Sentinel / Seata"]
```

微服务源码和原有架构代码完整保留，用于后续架构研究和云原生演示。当前不作为第一版生产部署入口。

## 12. 技术栈

### 12.1 单体版

| 分类 | 技术 |
|---|---|
| 后端 | Java 8 目标代码、Spring Boot 2.5.14 |
| 权限 | Spring Security、JWT、Redis 登录态 |
| 数据访问 | MyBatis、MyBatis-Plus、PageHelper |
| 工作流 | Flowable 6.7.2、BPMN |
| 数据库 | MySQL |
| 缓存 | Redis |
| 调度 | Quartz |
| 前端 | Vue 2.6、Vue Router 3、Vuex 3 |
| UI | Element UI 2.15 |
| 图表与设计器 | ECharts、bpmn-js |

### 12.2 保留的微服务版

| 分类 | 技术 |
|---|---|
| 基础框架 | Spring Boot 2.7.18 |
| 微服务 | Spring Cloud 2021.0.8 |
| 服务治理 | Spring Cloud Alibaba 2021.0.5.0 |
| 网关 | Spring Cloud Gateway |
| 注册与配置 | Nacos |
| 服务调用 | OpenFeign |
| 流量保护 | Sentinel |
| 分布式事务 | Seata |
| 服务监控 | Spring Boot Admin |

## 13. 仓库结构

```text
opshub
|-- pmhub-boot                 # 第一版使用的单体工程
|   |-- pmhub-admin            # 单体启动模块，端口 5010
|   |-- pmhub-common           # 通用组件
|   |-- pmhub-framework        # 安全、数据源、Redis 等配置
|   |-- pmhub-system           # 用户、角色、菜单和日志
|   |-- pmhub-project          # 应用、工单、成员、附件和动态
|   |-- pmhub-workflow         # Flowable 流程与审批
|   |-- pmhub-quartz           # 定时任务
|   |-- pmhub-generator        # 保留源码，第一版菜单隐藏
|   |-- pmhub-oa               # 保留源码，第一版不启用
|   |-- pmhub-ui               # 单体版前端
|   `-- sql                    # 初始化、菜单升级和回滚 SQL
|-- pmhub-gateway              # 保留的微服务网关
|-- pmhub-auth                 # 保留的认证服务
|-- pmhub-api                  # 保留的 Feign 接口
|-- pmhub-base                 # 保留的微服务公共组件
|-- pmhub-modules              # 保留的微服务业务模块
|-- pmhub-monitor              # 保留的监控中心
|-- pmhub-ui                   # 保留的微服务版前端
|-- docker                     # 原微服务容器文件，非第一版入口
|-- scripts                    # 构建、部署和安全检查脚本
|-- packages                   # 当前阶段离线安装包
|-- docs                       # 实施、部署、排错、命令和截图归档
`-- LICENSE
```

内部目录继续使用 `pmhub` 命名，用于保持 Maven 坐标、Java 包、接口路径和脚本兼容。本阶段不批量重命名这些目录。

## 14. 本地环境

| 组件 | 版本或位置 |
|---|---|
| JDK | 8 或可构建 Java 8 目标代码的 JDK 17 |
| Maven | `D:\software\01environment\maven\apache-maven-3.6.3` |
| Node.js | 16.20.2 |
| npm | 8.19.4 |
| MySQL | 5.7 或 8.0 |
| Redis | 6.x |

仓库已归档 Node.js 16 安装包：

```text
packages/frontend/node-v16.20.2-win-x64.zip
```

详细环境文档：[docs/phase-1/README.md](docs/phase-1/README.md)

## 15. 初始化数据库

新环境执行：

```powershell
mysql -h 127.0.0.1 -P 3306 -uroot -p < pmhub-boot\sql\pmhub_20240305.sql
```

已有数据库先备份，再执行菜单升级：

```powershell
mysqldump -h 127.0.0.1 -P 3306 -uroot -p `
  --single-transaction --routines --triggers --events `
  opshub > opshub-before-menu.sql

mysql -h 127.0.0.1 -P 3306 -uroot -p opshub `
  < pmhub-boot\sql\opshub_menu_phase1.sql
```

需要撤销菜单调整时使用：

```powershell
mysql -h 127.0.0.1 -P 3306 -uroot -p opshub `
  < pmhub-boot\sql\opshub_menu_phase1_rollback.sql
```

执行后必须退出系统并重新登录，让 Redis 登录态和动态路由重新加载。

## 16. 构建与启动

### 16.1 构建单体后端

```powershell
Set-Location E:\files\project\opshub\pmhub-boot

& 'D:\software\01environment\maven\apache-maven-3.6.3\bin\mvn.cmd' `
  clean package -DskipTests
```

生成文件：

```text
pmhub-boot/pmhub-admin/target/pmhub-admin.jar
```

### 16.2 构建单体前端

```powershell
$nodeHome = 'D:\software\01environment\node16\node-v16.20.2-win-x64'
$env:Path = "$nodeHome;$env:Path"

Set-Location E:\files\project\opshub\pmhub-boot\pmhub-ui
node --version
npm --version
npm ci
npm run build:prod
```

生产文件生成到：

```text
pmhub-boot/pmhub-ui/dist
```

不要使用根目录 `pmhub-ui` 构建第一版，它属于保留的微服务版。

### 16.3 启动开发前端

```powershell
$nodeHome = 'D:\software\01environment\node16\node-v16.20.2-win-x64'
$env:Path = "$nodeHome;$env:Path"

Set-Location E:\files\project\opshub\pmhub-boot\pmhub-ui
npm run dev
```

## 17. 生产部署原则

当前服务器采用不可变发布目录和软链接切换：

```text
/opt/opshub
|-- releases/<版本>/
|   |-- opshub.jar
|   |-- web/
|   |-- health-check.sh
|   `-- opshub-web.tar.gz
|-- current -> releases/<当前版本>
|-- shared/upload/
|-- shared/logs/
`-- backups/
```

部署拓扑：

```mermaid
flowchart LR
    U["用户浏览器"] -->|"18080"| N["宿主机 Nginx"]
    N -->|"静态文件"| V["/opt/opshub/current/web"]
    N -->|"/prod-api"| J["OpsHub 127.0.0.1:5010"]
    J -->|"127.0.0.1:3307"| M["MySQL / opshub"]
    J -->|"127.0.0.1:6381"| R["opshub-redis"]
    J --> F["shared/upload 与 shared/logs"]
```

每次发布必须按以下顺序执行：

1. 本地生产构建。
2. 打包并计算 SHA-256。
3. 上传到新的版本目录。
4. 服务器再次计算 SHA-256。
5. 解压并校正文件权限和 SELinux 标签。
6. 切换 `current` 软链接。
7. 检查 Nginx 配置并重新加载。
8. 执行健康检查和浏览器验收。
9. 保留上一版本用于快速回滚。

全部命令见：[docs/deployment/06-完整命令执行记录.md](docs/deployment/06-完整命令执行记录.md)

## 18. 登录与账号安全

仓库不保存真实账号密码、数据库密码、Redis 密码、JWT 密钥或登录 Token。验收服务器的账号凭据只保存在：

```text
/root/opshub-credentials.txt
```

文件权限必须为 `600 root:root`。正式使用前应完成：

- 修改管理员和所有演示账号密码。
- 通过右上角“修改密码”由用户自行轮换密码。
- 停用不用的演示账号。
- 关闭注册、Swagger、Druid 和不必要的管理端点。
- 使用环境变量或受限配置文件提供数据库、Redis 和 JWT 配置。
- 定期备份数据库、上传文件和外置配置。

## 19. 验收截图

### 19.1 四种工单模板

![四种工单模板](docs/phase-3/assets/10-work-order-templates.png)

### 19.2 当前账号修改密码

![当前账号修改密码](docs/phase-3/assets/09-current-password.png)

### 19.3 六项运维工作台

![六项运维工作台](docs/phase-3/assets/11-ops-dashboard-six-sections.png)

完整截图索引：[docs/phase-3/README.md](docs/phase-3/README.md)

## 20. 文档索引

| 文档 | 内容 |
|---|---|
| [第一阶段实施文档](docs/phase-1/README.md) | Node 16、依赖安装、前端构建、菜单升级、排错、命令和截图 |
| [服务器部署归档](docs/deployment/README.md) | 服务器环境、数据库、账号、发布、登录、附件、改密和健康检查 |
| [常见错误排查](docs/deployment/04-常见错误排查与回滚.md) | 构建、MySQL、Redis、Flowable、Nginx、SELinux 和回滚 |
| [安装包与依赖](docs/deployment/05-安装包与依赖清单.md) | 当前阶段全部软件、镜像、安装包和校验信息 |
| [完整命令记录](docs/deployment/06-完整命令执行记录.md) | 从环境检查到上线验收的完整命令 |
| [验收截图](docs/phase-3/README.md) | 登录、角色、菜单、附件、改密、工单模板和工作台截图 |

## 21. 后续改造顺序

下一阶段严格按以下顺序推进：

1. 配置生产发布审批并跑通发起、通过、退回、拒绝、撤回和完成。
2. 配置数据库变更审批并完成相同验收。
3. 配置服务器权限申请及到期回收流程。
4. 增加应用负责人角色和验收账号。
5. 修复项目级数据越权问题。
6. 建立应用、工单、审批、附件和审计的完整回归清单。
7. 增加单体 Docker Compose、备份恢复和版本回滚演练。
8. 工单闭环稳定后，再评估资产、告警、Kubernetes 和自动发布接入。

在项目级数据权限完成前，不将 OpsHub 宣传为多租户平台；在没有真实采集来源前，不在工作台展示 CPU、内存、告警或服务器数量。

## 22. License

本项目保留仓库中的 `LICENSE` 文件，使用和分发前请阅读其条款。
