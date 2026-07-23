# OpsHub 一、二、三阶段服务器部署归档

本文档集记录 2026-07-23 在 `192.168.5.15` 上完成的 OpsHub 单体版真实部署过程。内容包含环境检查、数据库初始化与备份、菜单升级、三类账号、应用发布、登录验收、附件闭环、当前账号改密、工单模板、六项工作台、故障排查、回滚命令和截图。

## 1. 最终结果

| 项目 | 结果 |
|---|---|
| 访问地址 | `http://192.168.5.15:18080` |
| 当前发布目录 | `/opt/opshub/releases/20260723-231159` |
| 当前版本链接 | `/opt/opshub/current` |
| Java 后端 | `systemd` 服务 `opshub.service`，状态 `active` |
| 后端监听 | `127.0.0.1:5010`，不直接对外开放 |
| Redis | 独立容器 `opshub-redis`，状态 `healthy` |
| Redis 监听 | `127.0.0.1:6381`，不使用服务器已有的无密码 Redis |
| MySQL | 复用 `paismart-mysql`，独立数据库 `opshub` 和最小权限账号 |
| Web 入口 | 宿主机 Nginx `0.0.0.0:18080` |
| SELinux | `Enforcing`，已配置 Nginx 端口、静态文件和反向代理权限 |
| 防火墙 | 只新增 `18080/tcp` |
| 最终备份 | `/opt/opshub/backups/opshub-post-deploy-20260723-220337.sql.gz` |
| 备份 SHA-256 | `99cff8db42e4b5d474402d05357cd356a74d748a7fc852c4a45a651d7f4df9bd` |
| 当前前端包 SHA-256 | `e05605e602391cb22592828cdeb93e4321a8fb9d7a5c4901e2d736bec60d93e0` |

真实账号密码没有写入仓库。使用 root 登录服务器后查看：

```bash
cat /root/opshub-credentials.txt
```

该文件权限为 `600 root:root`。首次正式使用后应立即在页面中轮换三个账号密码，并同步删除或更新该文件。

## 2. 三阶段文档

| 阶段 | 文档 | 完成内容 |
|---|---|---|
| 阶段一 | [01-阶段一-服务器环境与基础设施.md](./01-阶段一-服务器环境与基础设施.md) | 服务器检查、端口规划、目录、运行账号、Redis、Nginx、SELinux、防火墙 |
| 阶段二 | [02-阶段二-数据库备份菜单与账号.md](./02-阶段二-数据库备份菜单与账号.md) | 数据库导入、基线备份、菜单升级、Flowable 修复、三类账号与角色 |
| 阶段三 | [03-阶段三-应用部署与登录验收.md](./03-阶段三-应用部署与登录验收.md) | Maven/Node 构建、发布目录、systemd、健康检查、浏览器和附件验收 |

辅助文档：

- [04-常见错误排查与回滚.md](./04-常见错误排查与回滚.md)
- [05-安装包与依赖清单.md](./05-安装包与依赖清单.md)
- [06-完整命令执行记录.md](./06-完整命令执行记录.md)

原始验收记录位于 [records](./records)，页面截图位于 [../phase-3/assets](../phase-3/assets)。第一阶段前端改造文档仍保留在 [../phase-1/README.md](../phase-1/README.md)。

## 3. 部署拓扑

```mermaid
flowchart LR
    U["浏览器"] -->|"HTTP 18080"| N["宿主机 Nginx"]
    N -->|"静态文件"| W["/opt/opshub/current/web"]
    N -->|"/prod-api"| J["OpsHub Java 127.0.0.1:5010"]
    J -->|"127.0.0.1:3307"| M["paismart-mysql / opshub"]
    J -->|"127.0.0.1:6381"| R["opshub-redis"]
    J --> F["shared/upload 与 shared/logs"]
```

没有覆盖服务器现有的 80、8088、8091、3307、6380 和 16379 服务。MySQL 与 Redis 后端端口均只监听本机。

## 4. 验收结论

| 验收项 | 结果 |
|---|---|
| 首页 `/` | HTTP 200 |
| 验证码 `/prod-api/captchaImage` | HTTP 200，`captchaEnabled=false` |
| 三类账号登录 | 全部 HTTP/API 200 |
| 管理员菜单 | 应用、工单、审批、文档、审计、用户权限、系统设置 |
| 审批人菜单 | 应用、工单、审批、文档；无用户与系统设置 |
| 普通成员菜单 | 应用、工单、文档；无审批、审计和系统设置 |
| 非管理员用户管理接口 | HTTP 403 |
| 验收应用 | 三类账号均能看到 1 条应用 |
| 附件上传 | 允许的 `.txt` 上传成功 |
| 附件下载 | 下载 SHA-256 与原文件一致 |
| 附件删除 | 删除成功，列表从 1 恢复为 0 |
| Swagger / Druid 外部入口 | HTTP 404 |
| 最终数据库备份 | `gzip -t` 和 SHA-256 校验通过 |
| 当前账号修改密码 | 普通成员可从右上角直接进入本人改密页 |
| 运维工单模板 | 发布、变更、巡检、故障四种类型均显示 |
| 运维工作台 | 六个真实数据区域完成浏览器验收 |

## 5. 截图索引

### 登录页

![OpsHub 登录页](../phase-3/assets/01-login-page.png)

### 管理员工作台

![管理员工作台](../phase-3/assets/02-admin-dashboard.png)

### 文档与附件

![文档与附件](../phase-3/assets/03-documents-page.png)

### 变更审批人

![变更审批人](../phase-3/assets/04-approver-dashboard.png)

### 普通运维成员

![普通运维成员](../phase-3/assets/05-member-dashboard.png)

### 当前账号修改密码

![当前账号修改密码](../phase-3/assets/09-current-password.png)

### 四种运维工单模板

![四种运维工单模板](../phase-3/assets/10-work-order-templates.png)

### 六项运维工作台

![六项运维工作台](../phase-3/assets/11-ops-dashboard-six-sections.png)
