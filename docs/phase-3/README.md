# OpsHub 第三阶段验收截图

本目录归档 2026-07-23 在 `192.168.5.15` 完成生产部署后的页面和服务器验收截图。账号密码没有出现在截图或仓库中，真实凭据仅保存在服务器 `/root/opshub-credentials.txt`。

## 1. 页面与权限验收

### 1.1 登录页

![OpsHub 登录页](assets/01-login-page.png)

### 1.2 管理员工作台

![管理员工作台](assets/02-admin-dashboard.png)

管理员可访问应用、工单、变更审批、文档、审计、用户权限和系统设置。

### 1.3 文档与附件

![文档与附件](assets/03-documents-page.png)

验收过程完成了 `.txt` 文件上传、列表查询、下载哈希比对和删除闭环。

### 1.4 变更审批人工作台

![变更审批人工作台](assets/04-approver-dashboard.png)

变更审批人可访问应用、工单、审批和文档，不显示用户权限与系统设置。

### 1.5 普通运维成员工作台

![普通运维成员工作台](assets/05-member-dashboard.png)

普通运维成员可访问应用、工单和文档，不显示审批、审计与系统设置。

## 2. 服务器验收

### 2.1 环境预检

![服务器环境预检](assets/06-server-preflight.png)

### 2.2 数据库与菜单验证

![数据库与菜单验证](assets/07-database-validation.png)

### 2.3 服务健康检查

![服务健康检查](assets/08-service-health.png)

完整命令、原始文本记录、故障排查和回滚方法见 [一、二、三阶段服务器部署归档](../deployment/README.md)。
