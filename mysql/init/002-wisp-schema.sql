-- wisp-be 首版 5 张业务表空卷基线 DDL（与 wisp-be/description/architecture/data/wisp-mysql-schema.md 逐字对齐）
-- 说明：仅在 mysql-data 命名卷首次为空初始化时由官方入口自动执行。

CREATE TABLE IF NOT EXISTS wisp_employees (
    employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    display_name VARCHAR(128) NOT NULL,
    aliases_json JSON NOT NULL,
    department VARCHAR(128) NOT NULL DEFAULT '',
    title VARCHAR(128) NOT NULL DEFAULT '',
    auth_subject VARCHAR(255) COLLATE utf8mb4_bin NOT NULL,
    wisp_tree_id VARCHAR(128) COLLATE utf8mb4_bin NOT NULL,
    voice_dnd TINYINT(1) NOT NULL DEFAULT 0,
    status VARCHAR(32) NOT NULL DEFAULT 'active',
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (employee_id),
    UNIQUE KEY uk_wisp_employees_auth_subject (auth_subject),
    UNIQUE KEY uk_wisp_employees_wisp_tree_id (wisp_tree_id),
    KEY idx_wisp_employees_lookup (status, department, display_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_artifacts (
    artifact_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    storage_uri VARCHAR(512) NOT NULL,
    filename VARCHAR(255) NOT NULL,
    mime_type VARCHAR(128) NOT NULL,
    size_bytes BIGINT UNSIGNED NOT NULL,
    sha256 CHAR(64) COLLATE utf8mb4_bin NOT NULL,
    sensitivity_level VARCHAR(32) NOT NULL DEFAULT 'unclassified',
    approval_status VARCHAR(32) NOT NULL DEFAULT 'pending',
    withdrawn_at DATETIME(6) NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (artifact_id),
    KEY idx_wisp_artifacts_owner_time (employee_id, withdrawn_at, created_at),
    KEY idx_wisp_artifacts_approval (approval_status, sensitivity_level, created_at),
    KEY idx_wisp_artifacts_owner_sha (employee_id, sha256)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_work_notes (
    note_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    source_task_id VARCHAR(64) COLLATE utf8mb4_bin NULL,
    source_message_id VARCHAR(128) COLLATE utf8mb4_bin NULL,
    idempotency_key VARCHAR(128) COLLATE utf8mb4_bin NOT NULL,
    category VARCHAR(64) NOT NULL,
    content TEXT NOT NULL,
    tags_json JSON NOT NULL,
    visibility VARCHAR(32) NOT NULL DEFAULT 'private',
    supersedes_note_id CHAR(36) COLLATE utf8mb4_bin NULL,
    withdrawn_at DATETIME(6) NULL,
    version INT NOT NULL DEFAULT 1,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (note_id),
    UNIQUE KEY uk_wisp_work_notes_idem (employee_id, idempotency_key),
    KEY idx_wisp_work_notes_owner_vis (employee_id, withdrawn_at, visibility, updated_at),
    KEY idx_wisp_work_notes_owner_cat (employee_id, withdrawn_at, category, updated_at),
    KEY idx_wisp_work_notes_supersedes (supersedes_note_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_relays (
    relay_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    correlation_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    parent_relay_id CHAR(36) COLLATE utf8mb4_bin NULL,
    from_employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    to_employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    intent VARCHAR(32) NOT NULL,
    hop_count INT NOT NULL DEFAULT 0,
    no_reply_needed TINYINT(1) NOT NULL DEFAULT 0,
    status VARCHAR(32) NOT NULL DEFAULT 'waiting_reply',
    summary TEXT NOT NULL,
    expected_items_json JSON NOT NULL,
    reply_summary TEXT NULL,
    cited_note_ids_json JSON NOT NULL,
    owner_notified_at DATETIME(6) NULL,
    voice_reminded_at DATETIME(6) NULL,
    version INT NOT NULL DEFAULT 1,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (relay_id),
    KEY idx_wisp_relays_corr (correlation_id, created_at),
    KEY idx_wisp_relays_to_status (to_employee_id, status, updated_at),
    KEY idx_wisp_relays_from_status (from_employee_id, status, updated_at),
    KEY idx_wisp_relays_voice_remind (to_employee_id, status, voice_reminded_at, correlation_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_guidance_notes (
    guidance_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    employee_id VARCHAR(128) COLLATE utf8mb4_bin NOT NULL,
    topic VARCHAR(128) NOT NULL,
    guidance_text TEXT NOT NULL,
    source_summary VARCHAR(500) NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'active',
    expires_at DATETIME(6) NULL,
    consumed_at DATETIME(6) NULL,
    version INT NOT NULL DEFAULT 1,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (guidance_id),
    KEY idx_wisp_guidance_employee_status_expires (employee_id, status, expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
