-- 已有数据卷幂等增量迁移：wisp_artifacts 新增标准 PDF 渲染件元信息（10 列，位于 visibility 与 withdrawn_at 之间）
-- 适用版本：MySQL 8.4 LTS（与 wisp-deploy/mysql/init/002-wisp-schema.sql、app/infrastructure/mysql.py 及 wisp-mysql-schema.md 严格一致）
-- 幂等保障：全部 10 列新增均经 INFORMATION_SCHEMA.COLUMNS + PREPARE/EXECUTE/DEALLOCATE 动态判断，可连续安全执行 2 次及以上。

-- 按精确 AFTER 顺序逐列幂等新增 10 列（紧接 visibility 之后、位于 withdrawn_at 之前）
SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'render_status'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN render_status VARCHAR(24) NOT NULL DEFAULT ''skipped'' AFTER visibility',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'rendered_storage_uri'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN rendered_storage_uri VARCHAR(512) NULL AFTER render_status',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'rendered_mime_type'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN rendered_mime_type VARCHAR(128) NULL AFTER rendered_storage_uri',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'rendered_size_bytes'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN rendered_size_bytes BIGINT UNSIGNED NULL AFTER rendered_mime_type',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'rendered_sha256'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN rendered_sha256 CHAR(64) COLLATE utf8mb4_bin NULL AFTER rendered_size_bytes',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'rendered_page_count'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN rendered_page_count INT UNSIGNED NULL AFTER rendered_sha256',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'render_workflow_id'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN render_workflow_id VARCHAR(128) COLLATE utf8mb4_bin NULL AFTER rendered_page_count',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'render_gap_id'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN render_gap_id VARCHAR(64) COLLATE utf8mb4_bin NULL AFTER render_workflow_id',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'render_error_code'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN render_error_code VARCHAR(64) COLLATE utf8mb4_bin NULL AFTER render_gap_id',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'rendered_at'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN rendered_at DATETIME(6) NULL AFTER render_error_code',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
