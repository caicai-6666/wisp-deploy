-- 已有数据卷幂等增量迁移：wisp_artifacts 废除 approval_status 切换为 visibility，wisp_relays 补 cited_artifact_ids_json
-- 适用版本：MySQL 8.4 LTS（与 wisp-deploy/mysql/init/002-wisp-schema.sql 及 wisp-mysql-schema.md 严格一致）
-- 幂等保障：所有列增删、旧值回填与索引变更均经 INFORMATION_SCHEMA + PREPARE/EXECUTE/DEALLOCATE 动态判断，可安全重复执行 2 次及以上。

-- 1. wisp_artifacts 新增 visibility 列（默认 'private'）
SET @has_visibility := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'visibility'
);
SET @sql_add_visibility := IF(
    @has_visibility = 0,
    'ALTER TABLE wisp_artifacts ADD COLUMN visibility VARCHAR(16) NOT NULL DEFAULT ''private'' AFTER sensitivity_level',
    'DO 0'
);
PREPARE stmt FROM @sql_add_visibility;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 若旧列 approval_status 尚存在，将 'approved' 映射回填为 'shareable'（动态执行，重跑不报 Unknown column）
SET @has_approval_status := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND COLUMN_NAME = 'approval_status'
);
SET @sql_backfill_visibility := IF(
    @has_approval_status > 0,
    'UPDATE wisp_artifacts SET visibility = ''shareable'' WHERE approval_status = ''approved''',
    'DO 0'
);
PREPARE stmt FROM @sql_backfill_visibility;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 3. 若旧索引 idx_wisp_artifacts_approval 存在，先删除旧索引
SET @has_old_approval_idx := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND INDEX_NAME = 'idx_wisp_artifacts_approval'
);
SET @sql_drop_old_approval_idx := IF(
    @has_old_approval_idx > 0,
    'ALTER TABLE wisp_artifacts DROP INDEX idx_wisp_artifacts_approval',
    'DO 0'
);
PREPARE stmt FROM @sql_drop_old_approval_idx;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 4. 若旧列 approval_status 尚存在，删除旧列
SET @sql_drop_approval_status := IF(
    @has_approval_status > 0,
    'ALTER TABLE wisp_artifacts DROP COLUMN approval_status',
    'DO 0'
);
PREPARE stmt FROM @sql_drop_approval_status;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 5. 若新索引 idx_wisp_artifacts_public 不存在，创建全公司公开文件检索复合索引
SET @has_public_idx := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_artifacts'
      AND INDEX_NAME = 'idx_wisp_artifacts_public'
);
SET @sql_add_public_idx := IF(
    @has_public_idx = 0,
    'ALTER TABLE wisp_artifacts ADD KEY idx_wisp_artifacts_public (visibility, withdrawn_at, employee_id, updated_at)',
    'DO 0'
);
PREPARE stmt FROM @sql_add_public_idx;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 6. wisp_relays 新增 cited_artifact_ids_json 列（可空 JSON，应用固定写入 []）
SET @has_cited_artifacts := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_relays'
      AND COLUMN_NAME = 'cited_artifact_ids_json'
);
SET @sql_add_cited_artifacts := IF(
    @has_cited_artifacts = 0,
    'ALTER TABLE wisp_relays ADD COLUMN cited_artifact_ids_json JSON NULL AFTER cited_note_ids_json',
    'DO 0'
);
PREPARE stmt FROM @sql_add_cited_artifacts;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 7. 将存量 NULL 回填为空 JSON 数组 []
UPDATE wisp_relays SET cited_artifact_ids_json = JSON_ARRAY() WHERE cited_artifact_ids_json IS NULL;
