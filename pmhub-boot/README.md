# OpsHub 单体版

pmhub-boot 是 OpsHub 第一阶段推荐使用的后端实现。它将系统权限、应用协作、运维工单、Flowable 审批、Quartz 调度和文件管理集中在一个 Spring Boot 进程中，默认端口为 5010。

单体版适合作为当前开发和生产部署基线。完整项目定位、架构图、安全要求和改造计划见仓库根目录 README。

## 1. 模块结构

| 模块 | 职责 | 第一版使用情况 |
|---|---|---|
| pmhub-admin | 启动入口和运行配置 | 必需 |
| pmhub-common | 通用模型、工具和基础能力 | 必需 |
| pmhub-framework | 安全、Redis、数据源和框架配置 | 必需 |
| pmhub-system | 用户、角色、部门、菜单和日志 | 必需 |
| pmhub-project | 应用、工单、成员、文件和动态 | 必需 |
| pmhub-workflow | Flowable 流程、表单和审批 | 必需 |
| pmhub-quartz | 定时任务 | 保留，按权限开放 |
| pmhub-generator | 代码生成 | 保留源码，第一版隐藏菜单 |
| pmhub-oa | 企业微信和 OA 扩展 | 保留源码，第一版不启用 |
| pmhub-ui | Vue 2 前端 | 必需 |
| sql | 数据库初始化脚本 | 必需 |

内部模块继续使用 pmhub 命名，避免破坏 Maven 依赖、Java 包名和既有接口。

## 2. 运行环境

| 组件 | 建议版本 |
|---|---|
| JDK | 8 |
| Maven | 3.6+ |
| MySQL | 5.7 或 8.0 |
| Redis | 6.x |
| Node.js | 16.20.2 |
| npm | 8.19.4 |

## 3. 初始化数据库

执行：

~~~text
sql/pmhub_20240305.sql
~~~

脚本会创建 opshub 数据库并导入表结构、菜单、字典、管理员和演示数据。

Quartz 脚本位于：

~~~text
sql/quartz.sql
~~~

如果主初始化脚本已经包含 Quartz 表，不要重复执行。生产环境导入后应检查并清理演示账号、手机号、邮箱、项目和任务数据。

## 4. 后端配置

主配置：

~~~text
pmhub-admin/src/main/resources/application.yml
~~~

本地环境配置：

~~~text
pmhub-admin/src/main/resources/application-local.yml
~~~

默认激活 local 环境。单体版使用以下环境变量：

| 环境变量 | 说明 | 默认值 |
|---|---|---|
| DB_HOST | MySQL 地址 | 127.0.0.1 |
| DB_PORT | MySQL 端口 | 3306 |
| DB_NAME | 数据库名 | opshub |
| DB_USERNAME | 数据库用户 | root |
| DB_PASSWORD | 数据库密码 | 空 |
| REDIS_HOST | Redis 地址 | 127.0.0.1 |
| REDIS_PORT | Redis 端口 | 6379 |
| REDIS_DATABASE | Redis 库编号 | 0 |
| REDIS_PASSWORD | Redis 密码 | 空 |
| OPSHUB_TOKEN_SECRET | JWT 签名密钥 | 无，必须配置 |
| OPSHUB_UPLOAD_PATH | 上传目录 | ./upload |
| OPSHUB_LOG_PATH | 日志目录 | ./logs/opshub |

PowerShell 示例：

~~~powershell
$env:DB_HOST = "127.0.0.1"
$env:DB_PORT = "3306"
$env:DB_NAME = "opshub"
$env:DB_USERNAME = "root"
$env:DB_PASSWORD = "请填写数据库密码"
$env:REDIS_HOST = "127.0.0.1"
$env:REDIS_PORT = "6379"
$env:REDIS_PASSWORD = ""
$env:OPSHUB_TOKEN_SECRET = "请替换为至少 64 字节的随机字符串"
$env:OPSHUB_UPLOAD_PATH = "E:/data/opshub/upload"
$env:OPSHUB_LOG_PATH = "E:/data/opshub/logs"
~~~

## 5. 构建和启动后端

在 pmhub-boot 目录执行：

~~~powershell
mvn clean package -DskipTests
java -jar pmhub-admin/target/pmhub-admin.jar
~~~

也可以运行启动类：

~~~text
pmhub-admin/src/main/java/com/laigeoffer/pmhub/PmhubApplication.java
~~~

服务地址：

~~~text
http://localhost:5010
~~~

## 6. 启动前端

~~~powershell
cd pmhub-ui
npm ci --legacy-peer-deps --no-audit --no-fund
npm run dev
~~~

前端默认运行在：

~~~text
http://localhost:1024
~~~

开发代理会把 /dev-api 请求转发到 http://127.0.0.1:5010。

## 7. 生产构建

后端：

~~~powershell
mvn clean package -DskipTests
~~~

输出文件：

~~~text
pmhub-admin/target/pmhub-admin.jar
~~~

前端：

~~~powershell
cd pmhub-ui
npm ci --legacy-peer-deps --no-audit --no-fund
npm run build:prod
~~~

输出目录：

~~~text
pmhub-ui/dist
~~~

## 8. Docker 文件

docker 目录中保留了单体后端镜像文件：

~~~text
docker/Dockerfile
docker/Dockerfile.pre
docker/Dockerfile.prod
docker/Dockerfile.test
~~~

基础 Dockerfile 期望构建上下文中存在 app.jar：

~~~dockerfile
FROM openjdk:8-jdk
COPY app.jar /opt/app/app.jar
WORKDIR /opt/app
EXPOSE 5010
CMD ["/usr/local/openjdk-8/bin/java", "-Duser.timezone=GMT+08", "-Dsun.jnu.encoding=UTF-8", "-Dfile.encoding=UTF-8", "-jar", "/opt/app/app.jar"]
~~~

构建镜像前需要将 pmhub-admin.jar 复制为 docker/app.jar。数据库、Redis、上传目录和日志目录必须使用外部配置或持久化挂载。

## 9. 第一版菜单范围

菜单收敛已通过初始化 SQL 和独立升级脚本实现：

~~~text
sql/opshub_menu_phase1.sql
sql/opshub_menu_phase1_rollback.sql
~~~

建议普通用户只开放：

- 运维工作台
- 应用管理
- 运维工单
- 发起变更
- 待办审批
- 已办审批
- 我的申请
- 文档与附件

管理员额外开放：

- 流程配置
- 用户管理
- 角色管理
- 部门管理
- 菜单管理
- 字典管理
- 参数设置
- 登录日志
- 操作日志

代码生成、表单构建、Swagger 和测试工具通过菜单权限隐藏，不删除源码。

完整实施、命令、截图、排错和依赖清单位于：

~~~text
../docs/phase-1/README.md
~~~

## 10. 运维语义

| 原名称 | 界面目标名称 |
|---|---|
| 项目 | 应用 |
| 我的项目 | 我的应用 |
| 项目成员 | 应用成员 |
| 项目阶段 | 运行环境 |
| 任务 | 运维工单 |
| 子任务 | 执行步骤 |
| 任务评论 | 处理记录 |
| 项目文件 | 文档与附件 |
| 工作流 | 变更审批 |

第一阶段只修改菜单和界面文案，不重命名 Java 类、接口路径和数据库表。

## 11. 上线前检查

- 修改管理员和演示账号密码。
- 清理无关演示用户和个人信息。
- 配置强随机 OPSHUB_TOKEN_SECRET。
- 数据库和 Redis 只允许内网访问。
- 关闭生产 Swagger 和不需要的测试接口。
- 限制 Druid 管理页面访问来源。
- 检查上传目录权限和文件类型限制。
- 验证普通成员不能操作未参与的应用和工单。
- 配置数据库、附件和配置备份。
- 完成一次备份恢复和版本回滚演练。

## 12. 已知边界

- 当前项目级数据权限需要进一步加固，不适合直接作为开放式多租户平台。
- OA 和企业微信配置默认留空，未配置时不应启用对应功能。
- 代码生成、RocketMQ 和部分演示功能不是 OpsHub 第一版核心能力。
- 自动化发布、告警接入和 CMDB 不在第一版范围。

## 13. 许可证

本模块继承仓库根目录 MIT License。二次使用和分发时必须保留原许可证和版权声明。
