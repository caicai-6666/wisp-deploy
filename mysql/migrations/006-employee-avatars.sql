-- 已有数据卷幂等增量迁移：wisp_employees 新增员工头像元数据 3 列（avatar_storage_uri / avatar_mime_type / avatar_updated_at）
-- 适用版本：MySQL 8.4 LTS（与 wisp-deploy/mysql/init/002-wisp-schema.sql 及 wisp-mysql-schema.md 严格一致）
-- 幂等保障：列变更经 INFORMATION_SCHEMA.COLUMNS + PREPARE/EXECUTE/DEALLOCATE 动态判断，可安全重复执行 2 次及以上。

-- 1. wisp_employees 若缺 avatar_storage_uri，紧跟 status 列后新增
SET @has_avatar_storage_uri := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_employees'
      AND COLUMN_NAME = 'avatar_storage_uri'
);
SET @sql_add_avatar_storage_uri := IF(
    @has_avatar_storage_uri = 0,
    'ALTER TABLE wisp_employees ADD COLUMN avatar_storage_uri VARCHAR(512) NULL AFTER status',
    'DO 0'
);
PREPARE stmt FROM @sql_add_avatar_storage_uri;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. wisp_employees 若缺 avatar_mime_type，紧跟 avatar_storage_uri 列后新增
SET @has_avatar_mime_type := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_employees'
      AND COLUMN_NAME = 'avatar_mime_type'
);
SET @sql_add_avatar_mime_type := IF(
    @has_avatar_mime_type = 0,
    'ALTER TABLE wisp_employees ADD COLUMN avatar_mime_type VARCHAR(64) NULL AFTER avatar_storage_uri',
    'DO 0'
);
PREPARE stmt FROM @sql_add_avatar_mime_type;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 3. wisp_employees 若缺 avatar_updated_at，紧跟 avatar_mime_type 列后新增
SET @has_avatar_updated_at := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_employees'
      AND COLUMN_NAME = 'avatar_updated_at'
);
SET @sql_add_avatar_updated_at := IF(
    @has_avatar_updated_at = 0,
    'ALTER TABLE wisp_employees ADD COLUMN avatar_updated_at DATETIME(6) NULL AFTER avatar_mime_type',
    'DO 0'
);
PREPARE stmt FROM @sql_add_avatar_updated_at;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
