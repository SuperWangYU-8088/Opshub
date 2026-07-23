# OpsHub

OpsHub 是一个面向中小团队的运维协作与变更管理平台。系统以应用为管理对象，以运维工单承载发布、变更、巡检和故障处理，通过 Flowable 完成生产变更、数据库变更和权限申请等审批流程。

当前仓库由 PmHub 演进而来。第一阶段采用低侵入方式改造：保留原有 Java 包名、模块名、接口和数据库表结构，优先完成品牌清理、文档整理、菜单收敛和运维业务语义转换。

> 当前推荐运行 **pmhub-boot 单体版**。根目录微服务版完整保留，用于后续云原生部署和架构演进，不建议作为第一版生产部署入口。

## 1. 项目目标

OpsHub 第一版只解决六类问题：

1. 统一维护应用、负责人、成员、环境和相关文档。
2. 使用运维工单记录发布、变更、巡检和故障处理过程。
3. 对生产发布、数据库变更和服务器权限申请进行流程审批。
4. 保存执行步骤、处理记录、评论和附件。
5. 通过用户、角色、部门和菜单实现基础权限管理。
6. 通过登录日志、操作日志和项目动态保留审计记录。

第一版不建设 CMDB、指标监控、告警中心、SSH 执行、Ansible 编排、Kubernetes 管理、AI 助手和值班排班。发布、变更、巡检、故障统一作为工单类型，不拆分为多套重复模块。

## 2. 当前状态

| 项目 | 状态 | 说明 |
|---|---|---|
| 单体后端 | 已部署并验收 | Spring Boot 应用，仅监听服务器 `127.0.0.1:5010` |
| 单体前端 | 已部署并验收 | Node.js 16.20.2 构建，Nginx 对外提供服务 |
| 项目与任务 | 已完成菜单和工作台语义调整 | 应用、工单、审批、文档和审计入口已完成验收 |
| Flowable 审批 | 已有完整实现 | 可配置审批模型、表单、部署和待办 |
| 权限与审计 | 已完成三类账号验收 | 管理员、变更审批人和普通运维成员菜单相互隔离 |
| 微服务版 | 完整保留 | 暂作为参考实现，不作为第一版部署目标 |
| 菜单收敛 | 已完成生产升级 | 升级 SQL 已在备份后执行，并通过两次执行验证幂等性 |
| 运维字段扩展 | 暂不实施 | 第一阶段复用现有字段，避免修改 Java |

### 2.1 已部署环境

2026-07-23 已在 `192.168.5.15` 完成阶段一、阶段二和阶段三的部署与验收：

- 访问地址：`http://192.168.5.15:18080`
- 当前版本：`/opt/opshub/releases/20260723-215500`
- 后端服务：`opshub.service`
- Redis 容器：`opshub-redis`
- 最终数据库备份：`/opt/opshub/backups/opshub-post-deploy-20260723-220337.sql.gz`
- 三类账号凭据仅保存在服务器 `/root/opshub-credentials.txt`，文件权限为 `600`
- Swagger 和 Druid 外部入口均已关闭

完整环境准备、数据库升级、服务发布、登录验收、附件验证、排错和回滚记录见 [服务器部署归档](docs/deployment/README.md)。仓库不保存生产密码、Token 密钥和数据库凭据。

## 3. 功能映射

| 原有业务对象 | OpsHub 中的含义 |
|---|---|
| 项目 | 应用、系统或运维项目 |
| 项目阶段 | 开发、测试、预发、生产环境 |
| 项目成员 | 应用负责人、开发、测试、运维 |
| 任务 | 运维工单 |
| 子任务 | 工单执行步骤 |
| 任务评论 | 工单处理记录 |
| 项目文件 | SOP、部署手册、回滚方案和附件 |
| 工作流 | 变更审批 |
| 项目动态 | 应用和工单操作审计 |
| 定时任务 | 维护计划和系统调度 |
| 系统监控 | 当前应用自身的运行状态 |

## 4. 业务架构

下图来自项目原始设计，保留用于说明项目、任务、成员和审批之间的业务关系。第一阶段只调整业务名称，不删除原有能力。

![业务架构图](https://cdn.tobebetterjavaer.com/stutymore/laigeoffer-pmhub-%E4%B8%9A%E5%8A%A1%E5%A4%A7%E5%9B%BE.png)

OpsHub 中的主要业务链路：

~~~text
创建应用
  -> 维护应用成员和环境
  -> 创建运维工单
  -> 填写执行步骤、影响范围和回滚方案
  -> 发起变更审批
  -> 审批通过后执行
  -> 记录验证结果和处理过程
  -> 完成工单并保留审计记录
~~~

## 5. 技术架构

仓库同时保留单体版和微服务版。

### 5.1 单体版

~~~text
浏览器
  |
Nginx 或 Vue 开发服务器
  |
OpsHub 单体后端 :5010
  |-- MySQL
  |-- Redis
  |-- 上传文件目录
~~~

单体版包含系统管理、项目管理、任务管理、Flowable 工作流、Quartz、代码生成和 OA 扩展等模块。第一版只开放与 OpsHub 核心流程有关的菜单。

### 5.2 微服务版

~~~text
Vue 前端 :1024
  |
Gateway :6880
  |-- Auth :6800
  |-- System :6801
  |-- Generator :6802
  |-- Job :6803
  |-- Project :6806
  |-- Workflow :6808
  |-- Monitor :6888
~~~

微服务版依赖 Nacos、Redis、MySQL、Sentinel、Seata 和 OpenFeign。当前代码仍存在跨服务直接查询其他业务表等历史问题，因此暂不作为第一版生产部署方案。

### 5.3 原项目架构图

以下架构图和技术选型图继续保留，便于理解原始工程的完整设计。

![系统架构图](https://cdn.tobebetterjavaer.com/stutymore/01.%E4%BB%80%E4%B9%88%E6%98%AFPmHub-20240708113736.png)

![架构选型图](https://cdn.tobebetterjavaer.com/stutymore/PmHub%E6%9E%B6%E6%9E%84%E9%80%89%E5%9E%8B.png)

![技术架构图](https://cdn.tobebetterjavaer.com/stutymore/01.%E4%BB%80%E4%B9%88%E6%98%AFPmHub-20240702103552.png)

## 6. 技术栈

### 6.1 推荐使用的单体版

| 分类 | 技术 |
|---|---|
| 后端 | Java 8、Spring Boot 2.5.14 |
| 权限 | Spring Security、JWT、Redis 登录态 |
| 持久层 | MyBatis、MyBatis-Plus、PageHelper |
| 工作流 | Flowable 6.7.2、BPMN |
| 数据库 | MySQL |
| 缓存 | Redis |
| 调度 | Quartz |
| 接口文档 | Springfox Swagger |
| 前端 | Vue 2.6、Vue Router 3、Vuex 3 |
| UI | Element UI 2.15 |
| 图表与设计器 | ECharts、bpmn-js |

### 6.2 保留的微服务版

| 分类 | 技术 |
|---|---|
| 基础框架 | Spring Boot 2.7.18 |
| 微服务 | Spring Cloud 2021.0.8 |
| 微服务组件 | Spring Cloud Alibaba 2021.0.5.0 |
| 网关 | Spring Cloud Gateway |
| 注册与配置 | Nacos |
| 服务调用 | OpenFeign |
| 流量保护 | Sentinel |
| 分布式事务 | Seata |
| 服务监控 | Spring Boot Admin |

README 不再宣称当前代码已经实现 AI、LLM、完整告警中心或自动化发布，因为这些能力在现有业务源码中没有形成可用闭环。

## 7. 仓库结构

~~~text
opshub
├── pmhub-boot                 # 推荐使用的单体版
│   ├── pmhub-admin            # 单体启动模块，端口 5010
│   ├── pmhub-common           # 通用工具、注解和基础模型
│   ├── pmhub-framework        # 安全、数据源、Redis 等框架配置
│   ├── pmhub-system           # 用户、角色、部门、菜单和日志
│   ├── pmhub-project          # 项目、任务、成员、文件和动态
│   ├── pmhub-workflow         # Flowable 流程与审批
│   ├── pmhub-quartz           # 定时任务
│   ├── pmhub-generator        # 代码生成，第一版菜单隐藏
│   ├── pmhub-oa               # OA 扩展，第一版不启用
│   ├── pmhub-ui               # 单体版前端
│   └── sql                    # 单体版初始化 SQL
├── pmhub-gateway              # 微服务网关
├── pmhub-auth                 # 微服务认证中心
├── pmhub-api                  # 微服务 Feign 接口
├── pmhub-base                 # 微服务公共组件
├── pmhub-modules
│   ├── pmhub-system           # 系统服务，端口 6801
│   ├── pmhub-gen              # 生成器服务，端口 6802
│   ├── pmhub-job              # 调度服务，端口 6803
│   ├── pmhub-project          # 项目服务，端口 6806
│   └── pmhub-workflow         # 工作流服务，端口 6808
├── pmhub-monitor              # 监控中心，端口 6888
├── pmhub-ui                   # 微服务版前端
├── docker                     # 原微服务 Docker 文件
├── sql                        # 微服务版数据库脚本
├── docs                       # 原部署和开发文档
└── LICENSE                    # MIT License
~~~

内部目录仍使用 pmhub 命名，是为了保证 Maven 坐标、Java 包、接口和脚本兼容。当前阶段不要批量重命名这些目录。

## 8. 快速启动单体版

### 8.1 环境要求

建议使用以下环境：

| 组件 | 建议版本 |
|---|---|
| JDK | 8 |
| Maven | 3.6 或更高 |
| MySQL | 5.7 或 8.0 |
| Redis | 6.x |
| Node.js | 16.20.2 |
| npm | 8.19.4 |

不建议直接使用 Node.js 17 或更高版本运行旧版 Vue CLI，以免遇到 OpenSSL 兼容问题。

### 8.2 初始化数据库

单体版初始化脚本：

~~~text
pmhub-boot/sql/pmhub_20240305.sql
~~~

脚本会创建并使用 opshub 数据库。执行前应确认当前 MySQL 账号拥有创建数据库和建表权限。

已有数据库只执行菜单升级脚本：

~~~text
pmhub-boot/sql/opshub_menu_phase1.sql
~~~

对应回滚脚本：

~~~text
pmhub-boot/sql/opshub_menu_phase1_rollback.sql
~~~

Quartz 独立脚本位于：

~~~text
pmhub-boot/sql/quartz.sql
~~~

主初始化脚本已经包含项目所需的大部分结构和演示数据。生产环境使用前，应清理演示用户、手机号、邮箱和业务演示记录。

### 8.3 配置环境变量

单体版默认激活 local 配置：

~~~text
pmhub-boot/pmhub-admin/src/main/resources/application.yml
pmhub-boot/pmhub-admin/src/main/resources/application-local.yml
~~~

PowerShell 示例：

~~~powershell
$env:DB_HOST = "127.0.0.1"
$env:DB_PORT = "3306"
$env:DB_NAME = "opshub"
$env:DB_USERNAME = "root"
$env:DB_PASSWORD = "请填写数据库密码"

$env:REDIS_HOST = "127.0.0.1"
$env:REDIS_PORT = "6379"
$env:REDIS_DATABASE = "0"
$env:REDIS_PASSWORD = ""

$env:OPSHUB_TOKEN_SECRET = "请替换为至少 64 字节的随机字符串"
$env:OPSHUB_UPLOAD_PATH = "E:/data/opshub/upload"
$env:OPSHUB_LOG_PATH = "E:/data/opshub/logs"
~~~

Linux 示例：

~~~bash
export DB_HOST=127.0.0.1
export DB_PORT=3306
export DB_NAME=opshub
export DB_USERNAME=root
export DB_PASSWORD='请填写数据库密码'

export REDIS_HOST=127.0.0.1
export REDIS_PORT=6379
export REDIS_DATABASE=0
export REDIS_PASSWORD=''

export OPSHUB_TOKEN_SECRET='请替换为至少 64 字节的随机字符串'
export OPSHUB_UPLOAD_PATH=/data/opshub/upload
export OPSHUB_LOG_PATH=/data/opshub/logs
~~~

不要把生产数据库密码、Redis 密码、Token 密钥和第三方平台密钥提交到仓库。

### 8.4 构建并启动后端

~~~powershell
cd pmhub-boot
mvn clean package -DskipTests
java -jar pmhub-admin/target/pmhub-admin.jar
~~~

也可以在 IDE 中运行：

~~~text
pmhub-boot/pmhub-admin/src/main/java/com/laigeoffer/pmhub/PmhubApplication.java
~~~

后端默认地址：

~~~text
http://localhost:5010
~~~

### 8.5 启动前端

~~~powershell
cd pmhub-boot/pmhub-ui
npm ci --legacy-peer-deps --no-audit --no-fund
npm run dev
~~~

前端默认地址：

~~~text
http://localhost:1024
~~~

开发环境通过 /dev-api 代理到 http://127.0.0.1:5010，配置位置为 **pmhub-boot/pmhub-ui/vue.config.js**。

### 8.6 首次登录

初始化 SQL 包含管理员账号和演示数据。首次登录后应立即完成：

1. 修改管理员密码。
2. 删除或禁用无关演示用户。
3. 修改用户初始密码策略。
4. 检查角色、菜单和数据权限。
5. 关闭不需要的注册、测试和 Swagger 入口。

## 9. 前端构建

单体版前端：

~~~powershell
cd pmhub-boot/pmhub-ui
npm ci --legacy-peer-deps --no-audit --no-fund
npm run build:prod
~~~

产物生成在 **pmhub-boot/pmhub-ui/dist**。

微服务版前端：

~~~powershell
cd pmhub-ui
npm install
npm run build:prod
~~~

产物生成在 **pmhub-ui/dist**。仓库中现有的 dist 目录予以保留，但正式发布时应重新构建。

## 10. Nginx 参考配置

以下配置适用于单体版生产部署：

~~~nginx
server {
    listen 18080;
    server_name _;

    root /opt/opshub/current/web;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /prod-api/ {
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_pass http://127.0.0.1:5010/;
    }
}
~~~

不要将 MySQL、Redis、Druid、Swagger 或 Actuator 管理端点直接暴露到公网。

## 11. 生产部署目录

~~~text
/opt/opshub
├── releases
│   └── 20260723-215500
│       ├── opshub.jar
│       ├── web
│       ├── docker-compose.redis.yml
│       └── health-check.sh
├── current -> releases/20260723-215500
├── shared
│   ├── opshub.env
│   ├── upload
│   ├── logs
│   └── redis/data
└── backups
    ├── opshub-baseline-*.sql.gz
    └── opshub-post-deploy-*.sql.gz
~~~

`current` 软链接用于原子切换版本，`shared` 保存跨版本数据和仅限服务器读取的环境变量，`backups` 保存升级前后数据库备份。systemd 配置位于 `/etc/systemd/system/opshub.service`，Nginx 配置位于 `/etc/nginx/conf.d/opshub.conf`。

至少需要准备以下运维流程：

- 服务启动、停止和重启。
- 应用健康检查。
- MySQL 每日备份与恢复验证。
- 上传文件每日备份。
- 日志轮转和磁盘空间检查。
- 版本升级和快速回滚。
- 配置变更记录。

## 12. 微服务版说明

微服务版源码和架构图完整保留，但启动前需要额外准备：

- MySQL
- Redis
- Nacos
- Gateway
- Auth
- System
- Project
- Workflow
- 可选的 Sentinel、Seata、Job 和 Monitor

原始 Docker Compose 位于 **docker/docker-compose.yml**。该编排主要用于展示原微服务结构，缺少完整的前端发布、Seata 和自动数据库初始化流程，不应未经检查直接用于生产。

当前微服务版还需要优先修复：

1. 项目和工作流服务存在跨数据库直接查询。
2. 网关用户请求头构造后没有正确传递给下游。
3. 部分 Feign 降级工厂配置不匹配。
4. 部分权限标识存在拼写和表达式格式问题。
5. 服务级功能权限没有完全覆盖应用级成员权限。

## 13. 安全基线

部署前至少完成以下检查：

- 使用强随机 Token 密钥，并通过环境变量注入。
- 更换所有默认账号和默认密码。
- 清理初始化 SQL 中的个人信息和无关演示数据。
- 生产数据库和 Redis 不开放公网端口。
- 生产环境关闭 Swagger、Druid 外部访问和测试接口。
- 限制上传文件类型、大小和存储目录权限。
- 为数据库账号设置最小权限。
- 对管理员、审批人和普通成员分别授权。
- 验证用户不能编辑或删除自己未参与的应用和工单。
- 开启数据库、附件和配置备份，并定期恢复演练。

已移除微服务版对 Redis 清空方法的外部调用入口，Token 密钥、测试数据库凭据和 Nacos 密码均改为环境变量注入。微服务版仍未完成完整生产加固，在解决跨库查询、网关透传、服务权限和容器网络暴露问题前不得直接发布到公网。

## 14. OpsHub 改造顺序

### 第一阶段：低侵入整理

1. 已完成：清理品牌和无关宣传内容。
2. 已完成：重写项目文档和启动说明。
3. 进行中：菜单已调整为应用、工单和变更审批，页面字段文案待继续整理。
4. 已完成：通过菜单权限隐藏代码生成和开发工具。
5. 配置应用负责人、运维负责人和普通成员角色。
6. 预置发布、变更、巡检和故障工单模板。

### 第二阶段：最小业务扩展

只在实际使用证明有需要后增加：

- 应用编码、仓库地址、访问域名和部署环境。
- 工单风险等级、影响范围、验证方式和结构化回滚方案。
- 发布版本、镜像版本和执行结果。
- 故障开始时间、恢复时间、根因和复盘记录。

### 第三阶段：外部系统对接

优先对接已有平台，而不是在 OpsHub 内重复建设：

- 接收现有告警并自动创建工单。
- 记录 Jenkins 或其他流水线的构建发布结果。
- 链接 Grafana、日志平台和资产平台。

OpsHub 自身保持为协作、审批和审计中心，不直接承担监控采集和远程命令执行。

## 15. 文档索引

| 文档 | 位置 |
|---|---|
| 单体版说明 | pmhub-boot/README.md |
| 单体前端说明 | pmhub-boot/pmhub-ui/README.md |
| 第一阶段完整实施文档 | docs/phase-1/README.md |
| 一、二、三阶段服务器部署归档 | docs/deployment/README.md |
| 第三阶段验收截图索引 | docs/phase-3/README.md |
| 菜单升级脚本 | pmhub-boot/sql/opshub_menu_phase1.sql |
| 菜单回滚脚本 | pmhub-boot/sql/opshub_menu_phase1_rollback.sql |
| 微服务前端说明 | pmhub-ui/README.md |
| 原环境说明 | docs/安装环境.md |
| 原本地开发说明 | docs/本地开发环境配置教程.md |
| 原服务器启动说明 | docs/服务器启动教程.md |

原文档继续保留作为技术参考。若其中内容与本 README 冲突，以本 README 和当前源码配置为准。

## 16. 开源说明

本项目基于 PmHub 进行二次整理和运维场景改造。原项目代码采用 MIT License，原版权和许可证内容保留在 **LICENSE** 中。

二次使用、分发或发布时，应继续保留 MIT License 和原版权声明。OpsHub 的新增文档、品牌和后续改造内容不改变上游代码的许可证义务。
