-- 已有数据卷幂等增量迁移：wisp_work_notes 升级为文件系统元数据索引（路径/生成列/标题/摘要/SHA-256/体积/行数 + 活跃路径唯一约束 + 回填并移除旧 content 列）
-- 适用版本：MySQL 8.4 LTS（与 wisp-deploy/mysql/init/002-wisp-schema.sql、app/infrastructure/mysql.py 及 wisp-mysql-schema.md 严格一致）
-- 幂等保障：全部列新增/修改、回填、删列与唯一索引新增均经 INFORMATION_SCHEMA + PREPARE/EXECUTE/DEALLOCATE 动态判断，可连续安全执行 2 次及以上。

-- 1. 幂等新增 relative_path（先带空串默认值插入，回填占位路径 legacy/<note_id>.md，再对齐去掉默认值）
SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'relative_path'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_work_notes ADD COLUMN relative_path VARCHAR(512) NOT NULL DEFAULT '''' AFTER category',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

UPDATE wisp_work_notes
SET relative_path = CONCAT('legacy/', note_id, '.md')
WHERE relative_path = '';

SET @has_rel_default := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'relative_path'
      AND COLUMN_DEFAULT IS NOT NULL
);
SET @sql_stmt := IF(
    @has_rel_default > 0,
    'ALTER TABLE wisp_work_notes MODIFY COLUMN relative_path VARCHAR(512) NOT NULL',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 按精确 AFTER 顺序幂等新增 6 列：active_path / title / description / sha256 / size_bytes / line_count
SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'active_path'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_work_notes ADD COLUMN active_path VARCHAR(512) GENERATED ALWAYS AS (IF(withdrawn_at IS NULL, relative_path, NULL)) STORED AFTER relative_path',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'title'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_work_notes ADD COLUMN title VARCHAR(200) NOT NULL DEFAULT '''' AFTER active_path',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'description'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_work_notes ADD COLUMN description VARCHAR(500) NOT NULL DEFAULT '''' AFTER title',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'sha256'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_work_notes ADD COLUMN sha256 CHAR(64) COLLATE utf8mb4_bin NOT NULL DEFAULT '''' AFTER description',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'size_bytes'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_work_notes ADD COLUMN size_bytes BIGINT UNSIGNED NOT NULL DEFAULT 0 AFTER sha256',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has_col := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'line_count'
);
SET @sql_stmt := IF(
    @has_col = 0,
    'ALTER TABLE wisp_work_notes ADD COLUMN line_count INT UNSIGNED NOT NULL DEFAULT 0 AFTER size_bytes',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 3. 若存在旧 content 列：先对 sha256 = '' 的存量行回填元数据，再移除 content 列
SET @has_content := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND COLUMN_NAME = 'content'
);
SET @sql_backfill := IF(
    @has_content > 0,
    'UPDATE wisp_work_notes SET title = LEFT(SUBSTRING_INDEX(REPLACE(content, CHAR(13), ''''), CHAR(10), 1), 200), description = LEFT(TRIM(REPLACE(REPLACE(content, CHAR(13), '' ''), CHAR(10), '' '')), 500), sha256 = SHA2(content, 256), size_bytes = OCTET_LENGTH(content), line_count = IF(OCTET_LENGTH(content) = 0, 0, LENGTH(content) - LENGTH(REPLACE(content, CHAR(10), '''')) + 1) WHERE sha256 = ''''',
    'DO 0'
);
PREPARE stmt FROM @sql_backfill;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @sql_drop_content := IF(
    @has_content > 0,
    'ALTER TABLE wisp_work_notes DROP COLUMN content',
    'DO 0'
);
PREPARE stmt FROM @sql_drop_content;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 4. 若无活跃路径唯一索引 uq_work_notes_emp_active_path，幂等新增
SET @has_idx := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND INDEX_NAME = 'uq_work_notes_emp_active_path'
);
SET @sql_stmt := IF(
    @has_idx = 0,
    'ALTER TABLE wisp_work_notes ADD UNIQUE KEY uq_work_notes_emp_active_path (employee_id, active_path)',
    'DO 0'
);
PREPARE stmt FROM @sql_stmt;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
