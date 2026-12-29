-- 已有数据卷幂等增量迁移：wisp_guidance_notes 升级 Guidance Box 任务箱（5 状态机 + 11 新列 + 3 新索引 + 旧态回填）
-- 适用版本：MySQL 8.4 LTS（与 wisp-deploy/mysql/init/002-wisp-schema.sql 及 wisp-mysql-schema.md 严格一致）
-- 幂等保障：全部列修改/新增与索引新增均经 INFORMATION_SCHEMA + PREPARE/EXECUTE/DEALLOCATE 动态判断，可连续安全执行 2 次及以上。

-- 1. 幂等修改 status 默认值为 'pending'
SET @status_default := (
    SELECT COLUMN_DEFAULT
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_guidance_notes'
      AND COLUMN_NAME = 'status'
);
SET @sql_mod_status := IF(
    COALESCE(@status_default, '') <> 'pending',
    'ALTER TABLE wisp_guidance_notes MODIFY COLUMN status VARCHAR(32) NOT NULL DEFAULT ''pending''',
    'DO 0'
);
PREPARE stmt FROM @sql_mod_status;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 按精确 AFTER 顺序逐列新增 11 列（位于 consumed_at 与 version 之间）
SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'producer_agent'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN producer_agent VARCHAR(64) NOT NULL DEFAULT ''frozen_avatar'' AFTER consumed_at',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'priority'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN priority TINYINT NOT NULL DEFAULT 50 AFTER producer_agent',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'dedup_key'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN dedup_key VARCHAR(128) COLLATE utf8mb4_bin NULL AFTER priority',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'remind_interval_hours'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN remind_interval_hours INT NOT NULL DEFAULT 12 AFTER dedup_key',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'max_reminders'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN max_reminders INT NOT NULL DEFAULT 3 AFTER remind_interval_hours',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'remind_count'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN remind_count INT NOT NULL DEFAULT 0 AFTER max_reminders',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'next_remind_at'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN next_remind_at DATETIME(6) NULL AFTER remind_count',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'last_reminded_at'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN last_reminded_at DATETIME(6) NULL AFTER next_remind_at',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'last_wisp_updated_at'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN last_wisp_updated_at DATETIME(6) NULL AFTER last_reminded_at',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'progress_notes_json'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN progress_notes_json JSON NULL AFTER last_wisp_updated_at',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND COLUMN_NAME = 'resolution_summary'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN resolution_summary TEXT NULL AFTER progress_notes_json',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 3. 保留原有 4 键/索引，末尾按精确顺序动态新增 3 个复合索引
SET @has_idx := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND INDEX_NAME = 'idx_wisp_guidance_box_inject'
);
SET @sql_stmt := IF(
    @has_idx = 0,
    'ALTER TABLE wisp_guidance_notes ADD KEY idx_wisp_guidance_box_inject (employee_id, status, next_remind_at, priority, created_at)',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_idx := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND INDEX_NAME = 'idx_wisp_guidance_patrol'
);
SET @sql_stmt := IF(
    @has_idx = 0,
    'ALTER TABLE wisp_guidance_notes ADD KEY idx_wisp_guidance_patrol (status, expires_at, next_remind_at)',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_idx := (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wisp_guidance_notes' AND INDEX_NAME = 'idx_wisp_guidance_dedup'
);
SET @sql_stmt := IF(
    @has_idx = 0,
    'ALTER TABLE wisp_guidance_notes ADD KEY idx_wisp_guidance_dedup (employee_id, dedup_key, status)',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 4. 幂等迁移旧态与回填默认调度/进展字段
UPDATE wisp_guidance_notes SET status = 'pending' WHERE status = 'active';
UPDATE wisp_guidance_notes SET status = 'done' WHERE status = 'consumed';
UPDATE wisp_guidance_notes SET status = 'failed' WHERE status = 'dismissed';
UPDATE wisp_guidance_notes SET next_remind_at = created_at WHERE status IN ('pending', 'in_progress') AND next_remind_at IS NULL;
UPDATE wisp_guidance_notes SET progress_notes_json = JSON_ARRAY() WHERE progress_notes_json IS NULL;
