-- wisp-be 11 张业务表空卷基线 DDL（与 wisp-be/description/architecture/data/wisp-mysql-schema.md 逐字对齐）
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
    visibility VARCHAR(16) NOT NULL DEFAULT 'private',
    render_status VARCHAR(24) NOT NULL DEFAULT 'skipped',
    rendered_storage_uri VARCHAR(512) NULL,
    rendered_mime_type VARCHAR(128) NULL,
    rendered_size_bytes BIGINT UNSIGNED NULL,
    rendered_sha256 CHAR(64) COLLATE utf8mb4_bin NULL,
    rendered_page_count INT UNSIGNED NULL,
    render_workflow_id VARCHAR(128) COLLATE utf8mb4_bin NULL,
    render_gap_id VARCHAR(64) COLLATE utf8mb4_bin NULL,
    render_error_code VARCHAR(64) COLLATE utf8mb4_bin NULL,
    rendered_at DATETIME(6) NULL,
    withdrawn_at DATETIME(6) NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (artifact_id),
    KEY idx_wisp_artifacts_owner_time (employee_id, withdrawn_at, created_at),
    KEY idx_wisp_artifacts_owner_sha (employee_id, sha256),
    KEY idx_wisp_artifacts_public (visibility, withdrawn_at, employee_id, updated_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_work_notes (
    note_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    source_task_id VARCHAR(64) COLLATE utf8mb4_bin NULL,
    source_message_id VARCHAR(128) COLLATE utf8mb4_bin NULL,
    idempotency_key VARCHAR(128) COLLATE utf8mb4_bin NOT NULL,
    category VARCHAR(64) NOT NULL,
    relative_path VARCHAR(512) NOT NULL,
    active_path VARCHAR(512) GENERATED ALWAYS AS (IF(withdrawn_at IS NULL, relative_path, NULL)) STORED,
    title VARCHAR(200) NOT NULL DEFAULT '',
    description VARCHAR(500) NOT NULL DEFAULT '',
    sha256 CHAR(64) COLLATE utf8mb4_bin NOT NULL DEFAULT '',
    size_bytes BIGINT UNSIGNED NOT NULL DEFAULT 0,
    line_count INT UNSIGNED NOT NULL DEFAULT 0,
    tags_json JSON NOT NULL,
    visibility VARCHAR(32) NOT NULL DEFAULT 'private',
    supersedes_note_id CHAR(36) COLLATE utf8mb4_bin NULL,
    withdrawn_at DATETIME(6) NULL,
    version INT NOT NULL DEFAULT 1,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (note_id),
    UNIQUE KEY uk_wisp_work_notes_idem (employee_id, idempotency_key),
    UNIQUE KEY uq_work_notes_emp_active_path (employee_id, active_path),
    KEY idx_wisp_work_notes_owner_vis (employee_id, withdrawn_at, visibility, updated_at),
    KEY idx_wisp_work_notes_owner_cat (employee_id, withdrawn_at, category, updated_at),
    KEY idx_wisp_work_notes_supersedes (supersedes_note_id),
    KEY idx_wisp_work_notes_public (visibility, withdrawn_at, employee_id, updated_at)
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
    cited_artifact_ids_json JSON NULL,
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
    source_event_id CHAR(36) COLLATE utf8mb4_bin NULL,
    idempotency_key VARCHAR(128) COLLATE utf8mb4_bin NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'pending',
    expires_at DATETIME(6) NULL,
    consumed_at DATETIME(6) NULL,
    producer_agent VARCHAR(64) NOT NULL DEFAULT 'frozen_avatar',
    priority TINYINT NOT NULL DEFAULT 50,
    dedup_key VARCHAR(128) COLLATE utf8mb4_bin NULL,
    remind_interval_hours INT NOT NULL DEFAULT 12,
    max_reminders INT NOT NULL DEFAULT 3,
    remind_count INT NOT NULL DEFAULT 0,
    next_remind_at DATETIME(6) NULL,
    last_reminded_at DATETIME(6) NULL,
    last_wisp_updated_at DATETIME(6) NULL,
    progress_notes_json JSON NULL,
    resolution_summary TEXT NULL,
    version INT NOT NULL DEFAULT 1,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (guidance_id),
    KEY idx_wisp_guidance_employee_status_expires (employee_id, status, expires_at),
    INDEX idx_wisp_guidance_source_event (source_event_id),
    UNIQUE KEY uk_wisp_guidance_idem (employee_id, idempotency_key),
    KEY idx_wisp_guidance_box_inject (employee_id, status, next_remind_at, priority, created_at),
    KEY idx_wisp_guidance_patrol (status, expires_at, next_remind_at),
    KEY idx_wisp_guidance_dedup (employee_id, dedup_key, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_employee_pins (
    pin_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    pin_hash CHAR(64) COLLATE utf8mb4_bin NOT NULL,
    one_time TINYINT(1) NOT NULL DEFAULT 0,
    expires_at DATETIME(6) NULL,
    used_at DATETIME(6) NULL,
    revoked_at DATETIME(6) NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    PRIMARY KEY (pin_id),
    UNIQUE KEY uk_wisp_employee_pins_hash (pin_hash),
    KEY idx_wisp_employee_pins_emp (employee_id, revoked_at, expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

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

CREATE TABLE IF NOT EXISTS wisp_event_edges (
    event_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    parent_relay_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    child_relay_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    edge_type VARCHAR(32) NOT NULL DEFAULT 'continue',
    link_basis VARCHAR(32) NOT NULL DEFAULT 'llm_inferred',
    evidence_note_id CHAR(36) COLLATE utf8mb4_bin NULL,
    reason VARCHAR(200) NOT NULL DEFAULT '',
    claimed_by_run_id VARCHAR(64) NULL,
    created_at DATETIME(6) NOT NULL,
    PRIMARY KEY (event_id, parent_relay_id, child_relay_id),
    INDEX idx_wisp_event_edges_child (event_id, child_relay_id),
    INDEX idx_wisp_event_edges_parent (event_id, parent_relay_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_external_references (
    employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    ref_type VARCHAR(16) COLLATE utf8mb4_bin NOT NULL,
    ref_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    source VARCHAR(32) NOT NULL DEFAULT 'viewed',
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    last_referenced_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (employee_id, ref_type, ref_id),
    KEY idx_wisp_ext_refs_owner_time (employee_id, ref_type, last_referenced_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS wisp_chat_turn_citations (
    employee_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    task_id VARCHAR(64) COLLATE utf8mb4_bin NOT NULL,
    ref_type VARCHAR(16) COLLATE utf8mb4_bin NOT NULL,
    ref_id CHAR(36) COLLATE utf8mb4_bin NOT NULL,
    position INT NOT NULL DEFAULT 0,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (employee_id, task_id, ref_type, ref_id),
    KEY idx_wisp_turn_citations_owner_task (employee_id, task_id, position)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
