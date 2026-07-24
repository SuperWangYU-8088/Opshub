-- OpsHub 第二阶段业务与权限升级脚本
-- 适用范围：pmhub-boot 单体版
-- 特点：可重复执行；不删除原业务表、微服务源码或历史数据。
-- 执行前必须先完成整库备份。

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
START TRANSACTION;

-- 1. 第一版只保留四个有效角色：系统管理员、运维负责人、应用负责人、普通成员。
UPDATE `sys_role`
SET `role_name` = '系统管理员',
    `role_key` = 'admin',
    `role_sort` = 1,
    `status` = '0',
    `del_flag` = '0',
    `update_by` = 'admin',
    `update_time` = NOW(),
    `remark` = '管理用户、角色、菜单、字典、系统配置和全部业务数据'
WHERE `role_id` = 1;

UPDATE `sys_role`
SET `role_name` = '运维负责人',
    `role_key` = 'ops_lead',
    `role_sort` = 20,
    `data_scope` = '2',
    `status` = '0',
    `del_flag` = '0',
    `update_by` = 'admin',
    `update_time` = NOW(),
    `remark` = '查看全部应用和工单，负责生产变更审批与审计查看'
WHERE `role_id` = 201;

UPDATE `sys_role`
SET `role_name` = '普通成员',
    `role_key` = 'ops_member',
    `role_sort` = 40,
    `data_scope` = '2',
    `status` = '0',
    `del_flag` = '0',
    `update_by` = 'admin',
    `update_time` = NOW(),
    `remark` = '查看参与的应用，创建和处理自己的运维工单'
WHERE `role_id` = 202;

INSERT INTO `sys_role`
(`role_id`, `role_name`, `role_key`, `role_sort`, `data_scope`, `menu_check_strictly`, `dept_check_strictly`, `status`, `del_flag`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`)
VALUES
(203, '应用负责人', 'app_owner', 30, '2', 1, 1, '0', '0', 'admin', NOW(), 'admin', NOW(), '管理负责或参与的应用并审批本应用变更')
ON DUPLICATE KEY UPDATE
`role_name` = VALUES(`role_name`), `role_key` = VALUES(`role_key`), `role_sort` = VALUES(`role_sort`),
`data_scope` = VALUES(`data_scope`), `status` = '0', `del_flag` = '0', `update_by` = 'admin',
`update_time` = NOW(), `remark` = VALUES(`remark`);

-- 旧演示角色保留记录但停用，不删除历史关联。
UPDATE `sys_role`
SET `status` = '1', `update_by` = 'admin', `update_time` = NOW()
WHERE `role_id` NOT IN (1, 201, 202, 203) AND `del_flag` = '0';

-- 2. 运维工单类型字典。类型仍写入工单描述模板，不增加 Java 字段。
INSERT INTO `sys_dict_type`
(`dict_id`, `dict_name`, `dict_type`, `status`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`)
VALUES
(9001, '运维工单类型', 'ops_work_order_type', '0', 'admin', NOW(), 'admin', NOW(), 'OpsHub 第一版四种工单类型')
ON DUPLICATE KEY UPDATE
`dict_name` = VALUES(`dict_name`), `status` = '0', `update_by` = 'admin', `update_time` = NOW(), `remark` = VALUES(`remark`);

INSERT INTO `sys_dict_data`
(`dict_code`, `dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`)
VALUES
(900101, 1, '发布工单', 'release', 'ops_work_order_type', '', 'primary', 'N', '0', 'admin', NOW(), 'admin', NOW(), '版本上线、配置发布和回滚'),
(900102, 2, '变更工单', 'change', 'ops_work_order_type', '', 'warning', 'Y', '0', 'admin', NOW(), 'admin', NOW(), '数据库、网络、服务器和配置调整'),
(900103, 3, '巡检工单', 'inspection', 'ops_work_order_type', '', 'success', 'N', '0', 'admin', NOW(), 'admin', NOW(), '日常、周度和月度检查'),
(900104, 4, '故障工单', 'incident', 'ops_work_order_type', '', 'danger', 'N', '0', 'admin', NOW(), 'admin', NOW(), '故障发现、处理、恢复和复盘')
ON DUPLICATE KEY UPDATE
`dict_sort` = VALUES(`dict_sort`), `dict_label` = VALUES(`dict_label`), `dict_value` = VALUES(`dict_value`),
`dict_type` = VALUES(`dict_type`), `list_class` = VALUES(`list_class`), `is_default` = VALUES(`is_default`),
`status` = '0', `update_by` = 'admin', `update_time` = NOW(), `remark` = VALUES(`remark`);

-- 3. 应用管理与运维工单收敛为目录，补齐方案要求的子菜单。
UPDATE `sys_menu`
SET `menu_name` = '应用管理', `parent_id` = 0, `order_num` = 2, `path` = 'applications',
    `component` = NULL, `menu_type` = 'M', `visible` = '0', `status` = '0', `perms` = NULL,
    `icon` = 'tree', `update_by` = 'admin', `update_time` = NOW(), `remark` = '应用与运行环境管理目录'
WHERE `menu_id` = 2002;

UPDATE `sys_menu`
SET `menu_name` = '运维工单', `parent_id` = 0, `order_num` = 3, `path` = 'work-orders',
    `component` = NULL, `menu_type` = 'M', `visible` = '0', `status` = '0', `perms` = NULL,
    `icon` = 'form', `update_by` = 'admin', `update_time` = NOW(), `remark` = '发布、变更、巡检和故障工单目录'
WHERE `menu_id` = 2004;

INSERT INTO `sys_menu`
(`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`)
VALUES
(2300, '我的应用', 2002, 1, 'mine', 'pmhub-project/my-project/list', NULL, 1, 0, 'C', '0', '0', 'pmhub-project:my-project', 'list', 'admin', NOW(), 'admin', NOW(), '只展示当前用户可访问的应用'),
(2301, '应用回收站', 2002, 2, 'recycle', 'pmhub-project/my-project/recycle', NULL, 1, 0, 'C', '0', '0', 'pmhub-project:my-project', 'delete', 'admin', NOW(), 'admin', NOW(), '已删除应用的恢复查看入口'),
(2310, '我的工单', 2004, 1, 'mine', 'pmhub-project/my-task/list', NULL, 1, 0, 'C', '0', '0', 'pmhub-project:my-task', 'list', 'admin', NOW(), 'admin', NOW(), '当前用户参与的运维工单'),
(2311, '待我处理', 2004, 2, 'todo', 'pmhub-project/my-task/todo', NULL, 1, 0, 'C', '0', '0', 'pmhub-project:my-task', 'time-range', 'admin', NOW(), 'admin', NOW(), '当前用户负责执行的运维工单'),
(2312, '我发起的', 2004, 3, 'created', 'pmhub-project/my-task/created', NULL, 1, 0, 'C', '0', '0', 'pmhub-project:my-task', 'edit', 'admin', NOW(), 'admin', NOW(), '当前用户创建的运维工单'),
(2313, '已完成', 2004, 4, 'finished', 'pmhub-project/my-task/finished', NULL, 1, 0, 'C', '0', '0', 'pmhub-project:my-task', 'validCode', 'admin', NOW(), 'admin', NOW(), '已完成的运维工单')
ON DUPLICATE KEY UPDATE
`menu_name` = VALUES(`menu_name`), `parent_id` = VALUES(`parent_id`), `order_num` = VALUES(`order_num`),
`path` = VALUES(`path`), `component` = VALUES(`component`), `menu_type` = VALUES(`menu_type`),
`visible` = '0', `status` = '0', `perms` = VALUES(`perms`), `icon` = VALUES(`icon`),
`update_by` = 'admin', `update_time` = NOW(), `remark` = VALUES(`remark`);

UPDATE `sys_menu` SET `parent_id` = 2300, `update_by` = 'admin', `update_time` = NOW()
WHERE `parent_id` = 2002 AND `menu_type` = 'F';
UPDATE `sys_menu` SET `parent_id` = 2310, `update_by` = 'admin', `update_time` = NOW()
WHERE `parent_id` = 2004 AND `menu_type` = 'F';

-- 4. 变更审批只显示发起、我的申请、待办和已办；设计与发布仍仅管理员可见。
UPDATE `sys_menu` SET `menu_name` = '变更审批', `order_num` = 4, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 1062;
UPDATE `sys_menu` SET `menu_name` = '发起申请', `order_num` = 1, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 125;
UPDATE `sys_menu` SET `menu_name` = '我的申请', `order_num` = 2, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 126;
UPDATE `sys_menu` SET `menu_name` = '待办审批', `order_num` = 3, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 127;
UPDATE `sys_menu` SET `menu_name` = '已办审批', `order_num` = 4, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 129;
UPDATE `sys_menu` SET `visible` = '1', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` IN (128, 130);
UPDATE `sys_menu` SET `menu_name` = '流程配置', `order_num` = 10, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 1061;
UPDATE `sys_menu` SET `menu_name` = '流程分类' WHERE `menu_id` = 121;
UPDATE `sys_menu` SET `menu_name` = '表单配置' WHERE `menu_id` = 122;
UPDATE `sys_menu` SET `menu_name` = '流程模型' WHERE `menu_id` = 123;
UPDATE `sys_menu` SET `menu_name` = '流程部署' WHERE `menu_id` = 124;

-- 5. 系统状态只恢复安全的服务、缓存和定时任务页面。
-- Druid 连接池仍保持隐藏停用，并由 Nginx 返回 404。
UPDATE `sys_menu`
SET `menu_name` = '系统状态', `order_num` = 9, `visible` = '0', `status` = '0',
    `icon` = 'monitor', `update_by` = 'admin', `update_time` = NOW(), `remark` = '仅系统管理员可见'
WHERE `menu_id` = 2;
UPDATE `sys_menu` SET `parent_id` = 108, `order_num` = 3, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 109;
UPDATE `sys_menu` SET `menu_name` = '定时任务', `order_num` = 1, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 110;
UPDATE `sys_menu` SET `menu_name` = '服务状态', `order_num` = 2, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 112;
UPDATE `sys_menu` SET `menu_name` = '缓存状态', `order_num` = 3, `visible` = '0', `status` = '0', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` = 113;
UPDATE `sys_menu` SET `visible` = '1', `status` = '1', `update_by` = 'admin', `update_time` = NOW() WHERE `menu_id` IN (111, 114, 116, 117, 2157, 2164, 2163);

-- 6. 按角色重新生成菜单权限。管理员由系统超级管理员逻辑获得全部有效菜单。
DELETE FROM `sys_role_menu` WHERE `role_id` IN (201, 202, 203);

-- 运维负责人：完整应用和工单操作、变更办理、审计查看。
INSERT IGNORE INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT 201, `menu_id` FROM `sys_menu`
WHERE `menu_id` IN (2002,2300,2301,2004,2310,2311,2312,2313,1062,125,126,127,129,2200,108,500,501,109)
   OR `parent_id` IN (2300,2310)
   OR `menu_id` IN (1180,1181,1190,1191,1192,1193,1200,1201,1220,1221,1039,1042,1046);

-- 应用负责人：应用维护、工单处理和本应用变更审批；不授予删除与系统配置权限。
INSERT IGNORE INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT 203, `menu_id` FROM `sys_menu`
WHERE `menu_id` IN (2002,2300,2301,2004,2310,2311,2312,2313,1062,125,126,127,129,2200)
   OR (`parent_id` = 2300 AND `menu_id` NOT IN (2038))
   OR (`parent_id` = 2310 AND `menu_id` NOT IN (2049,2059))
   OR `menu_id` IN (1180,1181,1190,1191,1192,1193,1200,1201,1220,1221);

-- 普通成员：查看参与应用，创建/处理自己的工单，发起和查看个人审批。
INSERT IGNORE INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT 202, `menu_id` FROM `sys_menu`
WHERE `menu_id` IN (2002,2300,2301,2004,2310,2311,2312,2313,1062,125,126,127,129,2200,
                    2016,2031,2034,2035,2036,2044,2060,2066,2067,2068,2069,2115,
                    2018,2047,2048,2050,2051,2052,2053,2054,2055,2056,2057,2058,2122,2123,2126,2127,
                    1180,1181,1190,1191,1192,1193,1200,1201,1220,1221);

-- 7. 工作流分类和通用申请表单。Flowable 模型由 deploy/scripts/seed-workflows.sh 通过应用 API 部署。
-- 原项目部署任意 Flowable 模型时会更新此关联表，但基础 SQL 未创建它。
-- 这里只补最小兼容结构，不恢复采购、物料或报废业务菜单。
CREATE TABLE IF NOT EXISTS `pmhub_materials_scrapped_process` (
  `id` varchar(64) NOT NULL COMMENT '主键',
  `approved` varchar(16) DEFAULT NULL COMMENT '审批状态',
  `material_id` varchar(64) DEFAULT NULL COMMENT '历史物料标识',
  `instance_id` varchar(64) DEFAULT NULL COMMENT '流程实例ID',
  `deployment_id` varchar(64) DEFAULT NULL COMMENT '流程部署ID',
  `definition_id` varchar(128) DEFAULT NULL COMMENT '流程定义ID',
  `task_id` varchar(64) DEFAULT NULL COMMENT '流程任务ID',
  `created_by` varchar(64) DEFAULT NULL COMMENT '创建人',
  `created_time` datetime DEFAULT NULL COMMENT '创建时间',
  `updated_by` varchar(64) DEFAULT NULL COMMENT '更新人',
  `updated_time` datetime DEFAULT NULL COMMENT '更新时间',
  `type` varchar(64) DEFAULT NULL COMMENT '历史审批类型',
  `url` varchar(500) DEFAULT NULL COMMENT '历史详情地址',
  PRIMARY KEY (`id`),
  KEY `idx_material_id` (`material_id`),
  KEY `idx_definition_id` (`definition_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='Flowable 历史兼容关联表（OpsHub 不启用物料业务）';

INSERT INTO `pmhub_wf_category`
(`category_id`, `category_name`, `code`, `remark`, `create_by`, `create_time`, `update_by`, `update_time`, `del_flag`)
VALUES
(9001, '运维变更', 'ops_change', 'OpsHub 第一版生产发布、数据库变更和服务器权限申请', 'admin', NOW(), 'admin', NOW(), '0')
ON DUPLICATE KEY UPDATE
`category_name` = VALUES(`category_name`), `remark` = VALUES(`remark`), `update_by` = 'admin', `update_time` = NOW(), `del_flag` = '0';

INSERT INTO `pmhub_wf_form`
(`form_id`, `form_name`, `content`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`, `del_flag`)
VALUES
(90010001, '运维变更通用申请表',
'{"formRef":"opsChangeForm","formModel":"formData","size":"medium","labelPosition":"right","labelWidth":120,"formRules":"rules","gutter":15,"disabled":false,"span":24,"formBtns":true,"fields":[{"__config__":{"label":"申请标题","labelWidth":null,"showLabel":true,"changeTag":true,"tag":"el-input","tagIcon":"input","defaultValue":"","required":true,"layout":"colFormItem","span":24,"regList":[]},"__slot__":{"prepend":"","append":""},"__vModel__":"title","placeholder":"请输入申请标题","style":{"width":"100%"},"clearable":true,"readonly":false,"disabled":false},{"__config__":{"label":"所属应用","labelWidth":null,"showLabel":true,"changeTag":true,"tag":"el-input","tagIcon":"input","defaultValue":"","required":true,"layout":"colFormItem","span":24,"regList":[]},"__slot__":{"prepend":"","append":""},"__vModel__":"application","placeholder":"请输入应用名称或编码","style":{"width":"100%"},"clearable":true,"readonly":false,"disabled":false},{"__config__":{"label":"变更时间","tag":"el-date-picker","tagIcon":"date","defaultValue":null,"showLabel":true,"labelWidth":null,"span":24,"layout":"colFormItem","required":true,"regList":[],"changeTag":true},"__vModel__":"changeTime","placeholder":"请选择计划变更时间","type":"datetime","style":{"width":"100%"},"disabled":false,"clearable":true,"format":"yyyy-MM-dd HH:mm:ss","value-format":"yyyy-MM-dd HH:mm:ss","readonly":false},{"__config__":{"label":"变更内容","labelWidth":null,"showLabel":true,"tag":"el-input","tagIcon":"textarea","defaultValue":"","required":true,"layout":"colFormItem","span":24,"regList":[],"changeTag":true},"__vModel__":"changeContent","type":"textarea","placeholder":"请输入具体变更内容和执行步骤","autosize":{"minRows":4,"maxRows":8},"style":{"width":"100%"},"readonly":false,"disabled":false},{"__config__":{"label":"影响范围","labelWidth":null,"showLabel":true,"tag":"el-input","tagIcon":"textarea","defaultValue":"","required":true,"layout":"colFormItem","span":24,"regList":[],"changeTag":true},"__vModel__":"impactScope","type":"textarea","placeholder":"请输入影响的用户、服务和时间范围","autosize":{"minRows":3,"maxRows":6},"style":{"width":"100%"},"readonly":false,"disabled":false},{"__config__":{"label":"验证方法","labelWidth":null,"showLabel":true,"tag":"el-input","tagIcon":"textarea","defaultValue":"","required":true,"layout":"colFormItem","span":24,"regList":[],"changeTag":true},"__vModel__":"verification","type":"textarea","placeholder":"请输入变更后的验证步骤和通过标准","autosize":{"minRows":3,"maxRows":6},"style":{"width":"100%"},"readonly":false,"disabled":false},{"__config__":{"label":"回滚方案","labelWidth":null,"showLabel":true,"tag":"el-input","tagIcon":"textarea","defaultValue":"","required":true,"layout":"colFormItem","span":24,"regList":[],"changeTag":true},"__vModel__":"rollbackPlan","type":"textarea","placeholder":"请输入触发条件、回滚步骤和验证方法","autosize":{"minRows":4,"maxRows":8},"style":{"width":"100%"},"readonly":false,"disabled":false},{"__config__":{"label":"附件说明","labelWidth":null,"showLabel":true,"tag":"el-input","tagIcon":"textarea","defaultValue":"","required":false,"layout":"colFormItem","span":24,"regList":[],"changeTag":true},"__vModel__":"attachmentNote","type":"textarea","placeholder":"填写附件名称、SOP 或相关文档位置","autosize":{"minRows":2,"maxRows":4},"style":{"width":"100%"},"readonly":false,"disabled":false}]}',
'admin', NOW(), 'admin', NOW(), '包含申请标题、应用、时间、内容、影响、验证、回滚和附件说明', '0')
ON DUPLICATE KEY UPDATE
`form_name` = VALUES(`form_name`), `content` = VALUES(`content`), `update_by` = 'admin', `update_time` = NOW(),
`remark` = VALUES(`remark`), `del_flag` = '0';

COMMIT;
SET FOREIGN_KEY_CHECKS = 1;
