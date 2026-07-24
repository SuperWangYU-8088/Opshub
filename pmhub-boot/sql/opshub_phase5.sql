-- OpsHub 第五阶段：安全权限、工单状态机和结构化字段
-- MySQL 8.0；可重复执行。执行前必须完成整库备份。

SET NAMES utf8mb4;

SET @has_ops_status = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'ops_status'
);
SET @sql = IF(@has_ops_status = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN ops_status varchar(32) NOT NULL DEFAULT 'READY_TO_EXECUTE' COMMENT '运维工单状态' AFTER task_flow",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

UPDATE pmhub_project_task
SET ops_status = CASE
  WHEN execute_status = 2 THEN 'PENDING_VERIFY'
  WHEN execute_status = 1 THEN 'EXECUTING'
  WHEN EXISTS (
    SELECT 1 FROM pmhub_project_task_process ptp
    JOIN ACT_RU_EXECUTION are ON are.PROC_INST_ID_ = ptp.instance_id
    WHERE ptp.extra_id = pmhub_project_task.id AND ptp.approved = '0'
  ) THEN 'APPROVING'
  WHEN EXISTS (
    SELECT 1 FROM pmhub_project_task_process ptp
    WHERE ptp.extra_id = pmhub_project_task.id AND ptp.approved = '0' AND ptp.instance_id IS NULL
  ) THEN 'DRAFT'
  WHEN EXISTS (
    SELECT 1 FROM pmhub_project_task_process ptp
    WHERE ptp.extra_id = pmhub_project_task.id AND ptp.approved = '0' AND ptp.instance_id IS NOT NULL
  ) THEN 'READY_TO_EXECUTE'
  WHEN status = 2 THEN 'CLOSED'
  ELSE 'READY_TO_EXECUTE'
END
WHERE @has_ops_status = 0;

SET @has_ops_status_index = (
  SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND INDEX_NAME = 'idx_task_ops_status'
);
SET @sql = IF(@has_ops_status_index = 0,
  'ALTER TABLE pmhub_project_task ADD INDEX idx_task_ops_status (ops_status)',
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_work_order_no = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'work_order_no'
);
SET @sql = IF(@has_work_order_no = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN work_order_no varchar(64) NULL COMMENT '运维工单编号' AFTER ops_status",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

UPDATE pmhub_project_task
SET work_order_no = CONCAT('OPS-LEGACY-', UPPER(LEFT(REPLACE(id, '-', ''), 32)))
WHERE work_order_no IS NULL OR work_order_no = '';
ALTER TABLE pmhub_project_task MODIFY COLUMN work_order_no varchar(64) NOT NULL COMMENT '运维工单编号';

SET @has_work_order_no_index = (
  SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND INDEX_NAME = 'uk_task_work_order_no'
);
SET @sql = IF(@has_work_order_no_index = 0,
  'ALTER TABLE pmhub_project_task ADD UNIQUE INDEX uk_task_work_order_no (work_order_no)',
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_work_order_type = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'work_order_type'
);
SET @sql = IF(@has_work_order_type = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN work_order_type varchar(32) NOT NULL DEFAULT 'change' COMMENT '工单类型' AFTER work_order_no",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_risk_level = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'risk_level'
);
SET @sql = IF(@has_risk_level = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN risk_level varchar(16) NOT NULL DEFAULT 'medium' COMMENT '风险等级' AFTER work_order_type",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_impact_scope = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'impact_scope'
);
SET @sql = IF(@has_impact_scope = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN impact_scope varchar(500) NULL COMMENT '影响范围' AFTER risk_level",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_verification_plan = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'verification_plan'
);
SET @sql = IF(@has_verification_plan = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN verification_plan text NULL COMMENT '验证方案' AFTER impact_scope",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_rollback_plan = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'rollback_plan'
);
SET @sql = IF(@has_rollback_plan = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN rollback_plan text NULL COMMENT '回滚方案' AFTER verification_plan",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_planned_start_time = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'planned_start_time'
);
SET @sql = IF(@has_planned_start_time = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN planned_start_time datetime NULL COMMENT '计划开始时间' AFTER rollback_plan",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_planned_end_time = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'planned_end_time'
);
SET @sql = IF(@has_planned_end_time = 0,
  "ALTER TABLE pmhub_project_task ADD COLUMN planned_end_time datetime NULL COMMENT '计划结束时间' AFTER planned_start_time",
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

UPDATE pmhub_project_task
SET planned_start_time = COALESCE(planned_start_time, begin_time),
    planned_end_time = COALESCE(planned_end_time, end_time)
WHERE @has_planned_start_time = 0 OR @has_planned_end_time = 0;
