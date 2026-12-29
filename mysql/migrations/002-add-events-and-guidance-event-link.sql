-- MySQL 8.4 幂等增量迁移：新增第 7/8 张业务表 wisp_events、wisp_event_items，
-- 并为 wisp_guidance_notes 增量补充 source_event_id、idempotency_key 及对应索引。
-- 说明：MySQL 8.4 不支持 ALTER TABLE ... ADD COLUMN IF NOT EXISTS / ADD INDEX IF NOT EXISTS，
-- 因此对既有表的列与索引变更统一通过 INFORMATION_SCHEMA + PREPARE/EXECUTE/DEALLOCATE PREPARE 幂等执行。

CREATE TABLE IF NOT EXISTS wisp_events (
    event_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    title VARCHAR(200) NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'open',
    merged_into_event_id CHAR(36) COLLATE utf8mb4_bin NULL,
    summary TEXT NOT NULL,
    participant_ids_json JSON NOT NULL,
    root_employee_ids_json JSON NOT NULL,
    leaf_employee_ids_json JSON NOT NULL,
    stage2_status VARCHAR(32) NOT NULL DEFAULT 'pending',
    stage2_findings_json JSON NOT NULL,
    closure_check_json JSON NOT NULL,
    closed_at DATETIME(6) NULL,
    creation_idempotency_key VARCHAR(128) COLLATE utf8mb4_bin NULL,
    ontology_synced_version INT NOT NULL DEFAULT 0,
    first_relay_at DATETIME(6) NULL,
    last_relay_at DATETIME(6) NULL,
    version INT NOT NULL DEFAULT 1,
    created_at DATETIME(6) NOT NULL,
    updated_at DATETIME(6) NOT NULL,
    PRIMARY KEY (event_id),
    UNIQUE KEY uk_wisp_events_idem (creation_idempotency_key),
    INDEX idx_wisp_events_status_last (status, last_relay_at),
    INDEX idx_wisp_events_stage2_status (stage2_status, updated_at),
    INDEX idx_wisp_events_ontology_sync (status, ontology_synced_version, version),
    INDEX idx_wisp_events_merged_into (merged_into_event_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_event_items (
    event_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    relay_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    role_in_event VARCHAR(32) NOT NULL DEFAULT 'intermediate',
    hop_order INT NOT NULL DEFAULT 0,
    claimed_by_run_id VARCHAR(64) NULL,
    claimed_at DATETIME(6) NOT NULL,
    PRIMARY KEY (event_id, relay_id),
    INDEX idx_wisp_event_items_relay (relay_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 1. wisp_guidance_notes.source_event_id
SELECT COUNT(*) INTO @col_exists
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'wisp_guidance_notes'
  AND COLUMN_NAME = 'source_event_id';
SET @sql = IF(
    @col_exists = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN source_event_id CHAR(36) COLLATE utf8mb4_bin NULL AFTER source_summary',
    'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. wisp_guidance_notes.idempotency_key
SELECT COUNT(*) INTO @col_exists
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'wisp_guidance_notes'
  AND COLUMN_NAME = 'idempotency_key';
SET @sql = IF(
    @col_exists = 0,
    'ALTER TABLE wisp_guidance_notes ADD COLUMN idempotency_key VARCHAR(128) COLLATE utf8mb4_bin NULL AFTER source_event_id',
    'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 3. idx_wisp_guidance_source_event
SELECT COUNT(*) INTO @idx_exists
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'wisp_guidance_notes'
  AND INDEX_NAME = 'idx_wisp_guidance_source_event';
SET @sql = IF(
    @idx_exists = 0,
    'ALTER TABLE wisp_guidance_notes ADD INDEX idx_wisp_guidance_source_event (source_event_id)',
    'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 4. uk_wisp_guidance_idem
SELECT COUNT(*) INTO @idx_exists
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'wisp_guidance_notes'
  AND INDEX_NAME = 'uk_wisp_guidance_idem';
SET @sql = IF(
    @idx_exists = 0,
    'ALTER TABLE wisp_guidance_notes ADD UNIQUE KEY uk_wisp_guidance_idem (employee_id, idempotency_key)',
    'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
