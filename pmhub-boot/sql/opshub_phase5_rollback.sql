-- OpsHub 第五阶段回滚脚本。执行前必须完成整库备份。
SET NAMES utf8mb4;

SET @has_work_order_no_index = (
  SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND INDEX_NAME = 'uk_task_work_order_no'
);
SET @sql = IF(@has_work_order_no_index > 0,
  'ALTER TABLE pmhub_project_task DROP INDEX uk_task_work_order_no',
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @columns_to_drop = 'planned_end_time,planned_start_time,rollback_plan,verification_plan,impact_scope,risk_level,work_order_type,work_order_no';
SET @column_name = SUBSTRING_INDEX(@columns_to_drop, ',', 1);

SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'planned_end_time');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN planned_end_time', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'planned_start_time');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN planned_start_time', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'rollback_plan');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN rollback_plan', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'verification_plan');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN verification_plan', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'impact_scope');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN impact_scope', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'risk_level');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN risk_level', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'work_order_type');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN work_order_type', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SET @has_column = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'work_order_no');
SET @sql = IF(@has_column > 0, 'ALTER TABLE pmhub_project_task DROP COLUMN work_order_no', 'SELECT 1'); PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @has_ops_status_index = (
  SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND INDEX_NAME = 'idx_task_ops_status'
);
SET @sql = IF(@has_ops_status_index > 0,
  'ALTER TABLE pmhub_project_task DROP INDEX idx_task_ops_status',
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_ops_status = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pmhub_project_task' AND COLUMN_NAME = 'ops_status'
);
SET @sql = IF(@has_ops_status > 0,
  'ALTER TABLE pmhub_project_task DROP COLUMN ops_status',
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
