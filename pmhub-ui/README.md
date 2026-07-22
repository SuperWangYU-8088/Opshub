# OpsHub 微服务版前端

该前端对应根目录的 Spring Cloud 微服务版，默认通过网关 6880 端口访问后端。

第一阶段推荐使用 pmhub-boot/pmhub-ui。本目录完整保留，用于后续微服务和云原生部署，不删除现有源码、组件或构建产物。

## 环境

- Node.js 16.x
- npm 8.x

## 启动

~~~powershell
npm install
npm run dev
~~~

默认访问地址：

~~~text
http://localhost:1024
~~~

启动前应确认 vue.config.js 中的代理目标指向已启动的 Gateway。

## 构建

~~~powershell
npm run build:prod
~~~

构建产物位于 dist 目录。仓库中保留的 dist 是原有构建产物，正式发布时应重新构建。

## 检查

~~~powershell
npm run lint
~~~

微服务版上线前还需要验证 Nacos 配置、网关鉴权、服务间调用、跨库查询和 Seata 事务，不应只验证前端页面。
