-- OpsHub 第一阶段菜单升级脚本
-- 适用场景：已经导入过 pmhub_20240305.sql 的数据库。
-- 说明：只调整菜单名称、层级和显示状态，不删除业务表、源码或历史数据。

USE `opshub`;

START TRANSACTION;

-- 运维工作台由前端固定路由提供，这里同步虚拟首页名称。
UPDATE `sys_menu`
SET `menu_name` = '运维工作台', `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 2074;

-- 应用和工单改为独立一级菜单，路由地址保持兼容。
UPDATE `sys_menu`
SET `menu_name` = '应用管理',
    `parent_id` = 0,
    `order_num` = 2,
    `path` = 'pmhub-project/my-project',
    `update_by` = 'admin',
    `update_time` = NOW()
WHERE `menu_id` = 2002;

UPDATE `sys_menu`
SET `menu_name` = '运维工单',
    `parent_id` = 0,
    `order_num` = 3,
    `path` = 'pmhub-project/my-task',
    `update_by` = 'admin',
    `update_time` = NOW()
WHERE `menu_id` = 2004;

-- 原“项目管理”目录已无子菜单，仅隐藏并停用，不删除记录。
UPDATE `sys_menu`
SET `menu_name` = '运维协作（已收敛）',
    `visible` = '1',
    `status` = '1',
    `update_by` = 'admin',
    `update_time` = NOW()
WHERE `menu_id` = 2001;

-- 将流程办理和流程配置统一收进“变更审批”。
UPDATE `sys_menu`
SET `menu_name` = '变更审批', `order_num` = 4, `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 1062;

UPDATE `sys_menu`
SET `menu_name` = '审批流程配置',
    `parent_id` = 1062,
    `order_num` = 10,
    `path` = '/process',
    `update_by` = 'admin',
    `update_time` = NOW()
WHERE `menu_id` = 1061;

UPDATE `sys_menu` SET `menu_name` = '发起变更', `update_time` = NOW() WHERE `menu_id` = 125;
UPDATE `sys_menu` SET `menu_name` = '我的申请', `update_time` = NOW() WHERE `menu_id` = 126;
UPDATE `sys_menu` SET `menu_name` = '待办审批', `update_time` = NOW() WHERE `menu_id` = 127;
UPDATE `sys_menu` SET `menu_name` = '待签审批', `update_time` = NOW() WHERE `menu_id` = 128;
UPDATE `sys_menu` SET `menu_name` = '已办审批', `update_time` = NOW() WHERE `menu_id` = 129;
UPDATE `sys_menu` SET `menu_name` = '变更分类', `update_time` = NOW() WHERE `menu_id` = 121;
UPDATE `sys_menu` SET `menu_name` = '审批表单', `update_time` = NOW() WHERE `menu_id` = 122;
UPDATE `sys_menu` SET `menu_name` = '审批流程设计', `update_time` = NOW() WHERE `menu_id` = 123;
UPDATE `sys_menu` SET `menu_name` = '审批发布管理', `update_time` = NOW() WHERE `menu_id` = 124;

-- 文档入口复用应用列表和原项目附件接口，不增加 Java 模块。
INSERT INTO `sys_menu`
(`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`,
 `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`)
VALUES
(2200, '文档与附件', 0, 5, 'pmhub-project/document', 'pmhub-project/document/index', NULL, 1, 1,
 'C', '0', '0', 'project:manage:list', 'documentation', 'admin', NOW(), 'admin', NOW(), '按应用维护SOP、部署手册和回滚方案')
ON DUPLICATE KEY UPDATE
`menu_name` = VALUES(`menu_name`), `parent_id` = VALUES(`parent_id`), `order_num` = VALUES(`order_num`),
`path` = VALUES(`path`), `component` = VALUES(`component`), `visible` = VALUES(`visible`),
`status` = VALUES(`status`), `perms` = VALUES(`perms`), `icon` = VALUES(`icon`), `update_time` = NOW();

-- 日志从系统管理中独立为审计中心，原 /system/log 路由保持不变。
UPDATE `sys_menu`
SET `menu_name` = '审计中心',
    `parent_id` = 0,
    `order_num` = 6,
    `path` = 'system/log',
    `update_by` = 'admin',
    `update_time` = NOW()
WHERE `menu_id` = 108;

UPDATE `sys_menu` SET `menu_name` = '操作审计', `update_time` = NOW() WHERE `menu_id` = 500;
UPDATE `sys_menu` SET `menu_name` = '登录审计', `update_time` = NOW() WHERE `menu_id` = 501;

-- 用户、角色、团队和岗位保留在用户与权限下。
UPDATE `sys_menu`
SET `menu_name` = '用户与权限', `order_num` = 7, `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 1;

UPDATE `sys_menu` SET `menu_name` = '团队管理', `update_time` = NOW() WHERE `menu_id` = 103;

-- 菜单、字典、参数和通知归入系统设置；绝对子路由用于保持原访问地址。
INSERT INTO `sys_menu`
(`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`,
 `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`)
VALUES
(2201, '系统设置', 0, 8, 'settings', NULL, NULL, 1, 0,
 'M', '0', '0', '', 'setting', 'admin', NOW(), 'admin', NOW(), 'OpsHub系统设置目录')
ON DUPLICATE KEY UPDATE
`menu_name` = VALUES(`menu_name`), `parent_id` = VALUES(`parent_id`), `order_num` = VALUES(`order_num`),
`path` = VALUES(`path`), `visible` = VALUES(`visible`), `status` = VALUES(`status`),
`icon` = VALUES(`icon`), `update_time` = NOW();

UPDATE `sys_menu`
SET `parent_id` = 2201,
    `path` = CASE `menu_id`
               WHEN 102 THEN '/system/menu'
               WHEN 105 THEN '/system/dict'
               WHEN 106 THEN '/system/config'
               WHEN 107 THEN '/system/notice'
             END,
    `update_by` = 'admin',
    `update_time` = NOW()
WHERE `menu_id` IN (102, 105, 106, 107);

-- 隐藏第一阶段无关的运行监控和开发工具，源码与菜单数据均保留。
UPDATE `sys_menu`
SET `visible` = '1', `status` = '1', `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` IN (2, 3);

-- 继承原菜单的角色授权，保证普通角色升级后能看到新增父级和文档入口。
INSERT IGNORE INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT `role_id`, 2200 FROM `sys_role_menu` WHERE `menu_id` = 2002;

INSERT IGNORE INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT DISTINCT `role_id`, 2201 FROM `sys_role_menu` WHERE `menu_id` IN (102, 105, 106, 107);

INSERT IGNORE INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT `role_id`, 1062 FROM `sys_role_menu` WHERE `menu_id` = 1061;

COMMIT;
