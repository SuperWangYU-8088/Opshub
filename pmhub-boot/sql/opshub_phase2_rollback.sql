-- OpsHub 第二阶段快速回滚脚本
-- 注意：角色权限属于覆盖式调整，生产回滚应优先恢复执行前的整库备份。

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
START TRANSACTION;

UPDATE `sys_role` SET `role_name` = '超级管理员', `role_key` = 'admin', `role_sort` = 1,
`update_by` = 'admin', `update_time` = NOW(), `remark` = '超级管理员' WHERE `role_id` = 1;

DELETE FROM `sys_role_menu` WHERE `role_id` = 203;
DELETE FROM `sys_user_role` WHERE `role_id` = 203;
DELETE FROM `sys_role` WHERE `role_id` = 203;

UPDATE `sys_role` SET `role_name` = '变更审批人', `role_key` = 'opshub_approver', `role_sort` = 20,
`update_by` = 'admin', `update_time` = NOW(), `remark` = 'OpsHub 变更审批验收角色' WHERE `role_id` = 201;
UPDATE `sys_role` SET `role_name` = '普通运维成员', `role_key` = 'opshub_member', `role_sort` = 30,
`update_by` = 'admin', `update_time` = NOW(), `remark` = 'OpsHub 普通运维验收角色' WHERE `role_id` = 202;

DELETE FROM `sys_role_menu` WHERE `menu_id` IN (2300,2301,2310,2311,2312,2313);
DELETE FROM `sys_menu` WHERE `menu_id` IN (2300,2301,2310,2311,2312,2313);

UPDATE `sys_menu` SET `parent_id` = 2002 WHERE `parent_id` = 2300;
UPDATE `sys_menu` SET `parent_id` = 2004 WHERE `parent_id` = 2310;
UPDATE `sys_menu` SET `path` = 'pmhub-project/my-project', `component` = 'pmhub-project/my-project',
`menu_type` = 'C', `perms` = 'pmhub-project:my-project', `icon` = 'tree' WHERE `menu_id` = 2002;
UPDATE `sys_menu` SET `path` = 'pmhub-project/my-task', `component` = 'pmhub-project/my-task',
`menu_type` = 'C', `perms` = 'pmhub-project:my-task', `icon` = 'form' WHERE `menu_id` = 2004;

UPDATE `sys_menu` SET `parent_id` = 2, `order_num` = 1 WHERE `menu_id` = 109;
UPDATE `sys_menu` SET `menu_name` = '系统监控', `order_num` = 101, `visible` = '1', `status` = '1' WHERE `menu_id` = 2;

DELETE FROM `sys_dict_data` WHERE `dict_type` = 'ops_work_order_type';
DELETE FROM `sys_dict_type` WHERE `dict_type` = 'ops_work_order_type';
UPDATE `pmhub_wf_category` SET `del_flag` = '2' WHERE `category_id` = 9001;
UPDATE `pmhub_wf_form` SET `del_flag` = '2' WHERE `form_id` = 90010001;

COMMIT;
SET FOREIGN_KEY_CHECKS = 1;
