# OpsHub 第四阶段交付归档

本目录归档 2026-07-24 按《OpsHub 运维协作与变更管理平台改造方案》完成的第一版业务闭环、容器化部署、服务器验收、备份恢复和发布证据。

## 文档索引

| 文档 | 内容 |
|---|---|
| [01-改造差距审计.md](01-改造差距审计.md) | 对照方案逐项判断已完成、未完成和范围外内容 |
| [02-菜单字典角色升级.md](02-菜单字典角色升级.md) | SQL、菜单、四角色、四类工单和回滚 |
| [03-三套流程配置与办理.md](03-三套流程配置与办理.md) | BPMN、部署、真实审批闭环和 Flowable 修复 |
| [04-DockerCompose搭建.md](04-DockerCompose搭建.md) | 四服务架构、环境变量、构建、启动和健康检查 |
| [05-安装包与依赖清单.md](05-安装包与依赖清单.md) | Windows 构建依赖、服务器软件和容器镜像 |
| [06-完整命令执行记录.md](06-完整命令执行记录.md) | 从本地构建到服务器发布和双仓库推送的全部命令 |
| [07-备份恢复手册.md](07-备份恢复手册.md) | MySQL、Redis、附件的备份、校验、恢复和定时任务 |
| [08-升级与回滚手册.md](08-升级与回滚手册.md) | 版本目录、软链接切换、Compose 升级和数据库回退 |
| [09-常见错误排查.md](09-常见错误排查.md) | Node、Maven、MySQL、Redis、Flowable、Nginx 和权限排查 |
| [10-相关知识点说明.md](10-相关知识点说明.md) | 单体、权限、Flowable、Compose、备份和校验原理 |
| [11-最终验收清单.md](11-最终验收清单.md) | 第一版验收结论、证据和已知边界 |

## 截图

### 管理员菜单和工作台

![管理员菜单](assets/01-admin-menu-live.png)

![管理员工作台](assets/02-admin-dashboard.png)

### 角色工作台

![运维负责人工作台](assets/03-ops-lead-dashboard.png)

![普通成员工作台](assets/04-member-dashboard.png)

### 当前账号修改密码

![当前账号修改密码](assets/05-current-password.png)

### 工单和六项工作台

![四类工单模板](assets/06-work-order-templates.png)

![六项工作台](assets/07-dashboard-six-sections.png)

### 验收输出

![页面验收](assets/08-browser-acceptance.png)

![角色字典审批](assets/09-database-workflow.png)

![服务健康](assets/10-compose-health.png)

![备份恢复](assets/11-backup-restore.png)

![发布清单](assets/12-release-manifest.png)

## 服务器结果

- 生产入口：`http://192.168.5.15:18080`
- 隔离 Compose：`http://192.168.5.15:18081`
- 生产发布目录：`/opt/opshub/releases/20260724-085001`
- Compose 目录：`/opt/opshub-compose-phase4-20260724-083538/deploy`
- 两个入口均通过页面和健康检查。
- 18080 在本轮隔离验收期间没有中断。

## 凭据说明

仓库不保存任何账号密码。真实登录凭据仅保存在服务器 `/root/opshub-credentials.txt`，权限为 `600`。
