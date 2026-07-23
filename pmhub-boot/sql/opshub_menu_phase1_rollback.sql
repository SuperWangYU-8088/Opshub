-- OpsHub 第一阶段菜单回滚脚本
-- 仅用于撤销 opshub_menu_phase1.sql 对 sys_menu 和 sys_role_menu 的调整。
-- 执行前必须先备份数据库。

USE `opshub`;

START TRANSACTION;

DELETE FROM `sys_role_menu` WHERE `menu_id` IN (2200, 2201);
DELETE FROM `sys_menu` WHERE `menu_id` IN (2200, 2201);

UPDATE `sys_menu`
SET `menu_name` = '首页（别删）', `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 2074;

UPDATE `sys_menu`
SET `menu_name` = '项目管理', `parent_id` = 0, `order_num` = 2, `path` = 'pmhub-project',
    `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 2001;

UPDATE `sys_menu`
SET `menu_name` = '我的项目', `parent_id` = 2001, `order_num` = 1, `path` = 'my-project',
    `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 2002;

UPDATE `sys_menu`
SET `menu_name` = '我的任务', `parent_id` = 2001, `order_num` = 2, `path` = 'my-task',
    `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 2004;

UPDATE `sys_menu`
SET `menu_name` = '我的事务', `parent_id` = 0, `order_num` = 7, `path` = 'work',
    `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 1062;

UPDATE `sys_menu`
SET `menu_name` = '流程管理', `parent_id` = 0, `order_num` = 8, `path` = 'process',
    `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 1061;

UPDATE `sys_menu` SET `menu_name` = '发起流程', `update_time` = NOW() WHERE `menu_id` = 125;
UPDATE `sys_menu` SET `menu_name` = '我的流程', `update_time` = NOW() WHERE `menu_id` = 126;
UPDATE `sys_menu` SET `menu_name` = '待办任务', `update_time` = NOW() WHERE `menu_id` = 127;
UPDATE `sys_menu` SET `menu_name` = '待签任务', `update_time` = NOW() WHERE `menu_id` = 128;
UPDATE `sys_menu` SET `menu_name` = '已办任务', `update_time` = NOW() WHERE `menu_id` = 129;
UPDATE `sys_menu` SET `menu_name` = '流程分类', `update_time` = NOW() WHERE `menu_id` = 121;
UPDATE `sys_menu` SET `menu_name` = '表单设计', `update_time` = NOW() WHERE `menu_id` = 122;
UPDATE `sys_menu` SET `menu_name` = '流程设计', `update_time` = NOW() WHERE `menu_id` = 123;
UPDATE `sys_menu` SET `menu_name` = '部署管理', `update_time` = NOW() WHERE `menu_id` = 124;

UPDATE `sys_menu`
SET `menu_name` = '日志管理', `parent_id` = 1, `order_num` = 9, `path` = 'log',
    `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 108;
UPDATE `sys_menu` SET `menu_name` = '操作日志', `update_time` = NOW() WHERE `menu_id` = 500;
UPDATE `sys_menu` SET `menu_name` = '登录日志', `update_time` = NOW() WHERE `menu_id` = 501;

UPDATE `sys_menu`
SET `menu_name` = '系统管理', `order_num` = 100, `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` = 1;
UPDATE `sys_menu` SET `menu_name` = '部门管理', `update_time` = NOW() WHERE `menu_id` = 103;

UPDATE `sys_menu`
SET `parent_id` = 1,
    `path` = CASE `menu_id`
               WHEN 102 THEN 'menu'
               WHEN 105 THEN 'dict'
               WHEN 106 THEN 'config'
               WHEN 107 THEN 'notice'
             END,
    `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` IN (102, 105, 106, 107);

UPDATE `sys_menu`
SET `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW()
WHERE `menu_id` IN (2, 3);

COMMIT;
