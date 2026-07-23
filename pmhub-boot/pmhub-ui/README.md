# OpsHub 单体版前端

这是 OpsHub 推荐使用的 Vue 2 前端，对应单体后端 http://127.0.0.1:5010。

## 环境

- Node.js 16.20.2
- npm 8.19.4

## 启动

~~~powershell
npm ci --legacy-peer-deps --no-audit --no-fund
npm run dev
~~~

默认访问地址：

~~~text
http://localhost:1024
~~~

开发请求使用 /dev-api 前缀，并由 vue.config.js 转发到单体后端 5010 端口。

## 构建

生产环境：

~~~powershell
npm run build:prod
~~~

测试环境：

~~~powershell
npm run build:stage
~~~

构建产物位于 dist 目录。

依赖版本由 package-lock.json 锁定。不要提交 node_modules，也不要在未验证的情况下执行 npm update 或 npm audit fix --force。

## 主要目录

~~~text
src
├── api                 # 后端接口封装
├── assets              # 图片、图标和样式
├── components          # 通用组件和审批组件
├── layout              # 页面布局和侧边栏
├── router              # 静态路由
├── store               # Vuex 状态
├── utils               # 请求、权限和工具函数
└── views
    ├── dashboard       # 工作台
    ├── pmhub-project   # 应用和运维工单页面
    ├── workflow        # 变更审批页面
    ├── system          # 用户、角色、部门和菜单
    ├── monitor         # 日志和系统状态
    └── tool            # 开发工具，第一版隐藏菜单
~~~

内部目录和接口仍使用 pmhub 命名，当前阶段不要批量重命名。

## 环境文件

| 文件 | 用途 | API 前缀 |
|---|---|---|
| .env.development | 本地开发 | /dev-api |
| .env.production | 生产构建 | /prod-api |
| .env.staging | 测试构建 | /stage-api |

生产环境需要由 Nginx 将 /prod-api/ 转发到单体后端。

## 检查

~~~powershell
npm run lint
~~~

当前原项目 ESLint 历史基线仍有 8994 项问题，但生产构建已通过。不要在第一阶段全局执行 eslint --fix。

提交前至少确认登录、应用、工单、审批、用户权限和附件上传页面可以正常访问。第一阶段完整实施记录位于 ../../docs/phase-1/README.md。
