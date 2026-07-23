# OpsHub 第一阶段实施文档

本文档集记录 OpsHub 第一阶段第 1、2、3 步的真实实施过程，适用于 Windows 10/11、PowerShell 5.1、Node.js 16 和 npm 8。

## 1. 本阶段范围

本阶段只完成以下工作：

1. 准备独立 Node.js 16 环境，不覆盖电脑现有 Node.js 24。
2. 锁定单体前端依赖，完成全新安装、全量 ESLint 扫描和生产构建。
3. 将单体版菜单收敛为运维语义，增加文档与附件入口，保留原 Java、接口、表名和架构资源。
4. 将登录页背景替换为月球图片，并重新完成生产构建和页面截图验收。

本阶段没有增加 CMDB、告警中心、Kubernetes、自动化执行、AI 等新模块，也没有删除微服务版、架构图、Java 源码、SQL 表或原有工具源码。

## 2. 当前结果

| 项目 | 结果 | 说明 |
|---|---|---|
| Node.js | 通过 | 独立安装 16.20.2，原 Node.js 24 保留 |
| npm | 通过 | 使用 Node.js 16 自带 npm 8.19.4 |
| 依赖锁 | 通过 | 已生成并纳入 `package-lock.json` |
| 全新依赖安装 | 通过 | `npm ci` 安装 1663 个包，退出码 0 |
| ESLint 全量扫描 | 已执行、未通过 | 原项目历史基线 8994 项，详见排查文档 |
| 生产构建 | 通过 | `dist` 生成完成，退出码 0 |
| 菜单代码与 SQL | 通过静态检查 | 新装和已有数据库两种脚本均已准备 |
| 菜单数据库执行 | 待部署环境执行 | 当前没有连接用户的 MySQL，不伪造执行结果 |
| 登录页背景 | 通过 | 已换成月球图片并通过本地页面截图验收 |

## 3. 文档目录

| 文档 | 用途 |
|---|---|
| [01-Node16环境准备与安装.md](./01-Node16环境准备与安装.md) | 步骤一的安装、命令、知识点、排错和验收 |
| [02-前端依赖安装与生产构建.md](./02-前端依赖安装与生产构建.md) | 步骤二的依赖锁、安装、Lint、构建和问题处理 |
| [03-运维菜单收敛与数据库升级.md](./03-运维菜单收敛与数据库升级.md) | 步骤三的菜单设计、SQL、验证和回滚 |
| [04-常见错误排查手册.md](./04-常见错误排查手册.md) | 当前阶段所有已知错误和处理方法 |
| [05-安装包与依赖清单.md](./05-安装包与依赖清单.md) | Node 安装包、npm 依赖、版本和校验值 |
| [06-完整命令执行记录.md](./06-完整命令执行记录.md) | 可复制执行的完整命令顺序 |

## 4. 原始记录

`records` 目录保存实际命令输出：

- `01-node-environment.txt`：Node.js 和 npm 版本、路径、安装包校验值。
- `02-npm-ci.log`：完整 `npm ci` 输出。
- `03-eslint-full.log`：完整 ESLint 扫描结果。
- `03b-new-code-eslint.txt`：本阶段新增文档页面的 ESLint 通过记录。
- `04-build-prod.log`：完整生产构建输出。
- `05-menu-static-check.txt`：菜单脚本和组件静态检查。
- `dependencies-direct.json`：顶层依赖树。
- `dependencies-full.json`：完整依赖树。
- `dependency-lock-summary.txt`：锁文件与安装包摘要。

## 5. 截图

### Node.js 16 环境

![Node.js 16 环境验收](./assets/01-node16-environment.png)

### 锁定依赖安装

![npm ci 安装结果](./assets/02-npm-ci-success.png)

### OpsHub 月球背景登录页

![OpsHub 月球背景登录页](./assets/03-opshub-login-moon-background.png)

### ESLint 历史基线

![ESLint 历史基线](./assets/04-eslint-baseline.png)

### 生产构建成功

![生产构建成功](./assets/05-build-success.png)

### 菜单静态检查

![菜单静态检查](./assets/06-menu-static-check.png)

## 6. 快速验收

在 PowerShell 中执行：

```powershell
$nodeHome = "D:\software\01environment\node16\node-v16.20.2-win-x64"
$env:Path = "$nodeHome;$env:Path"

Set-Location "E:\files\project\opshub\pmhub-boot\pmhub-ui"
node --version
npm --version
npm ci --legacy-peer-deps --no-audit --no-fund
npm run build:prod
```

预期结果：

- `node --version` 输出 `v16.20.2`。
- `npm --version` 输出 `8.19.4`。
- `npm ci` 退出码为 0。
- 构建输出包含 `DONE Build complete`。
- `pmhub-ui/dist` 目录存在。

## 7. 重要说明

- 生产构建成功不等于业务功能已经完成回归测试。
- ESLint 当前未通过，原因是原项目存在大量历史风格和代码问题；本阶段没有大面积自动改写源码。
- 本阶段新增的文档与附件页面已单独通过 ESLint，退出码为 0。
- 菜单由数据库控制，必须在备份数据库后执行菜单升级 SQL，并重新登录或清理菜单缓存。
- `node_modules` 不提交仓库；精确依赖由 `package-lock.json` 锁定并通过 `npm ci` 恢复。
- Node.js 16 和 Vue 2 均已停止官方维护，本阶段选择它们是为了低风险兼容旧工程，不代表长期技术路线。
