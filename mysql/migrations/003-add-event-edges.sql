-- MySQL 8.4 幂等增量迁移：新增第 9 张业务表 wisp_event_edges（事件因果有向无环图显式边表）。
-- 说明：升级后与 agent-core 5 张框架表共库合计 14 张表（5 框架表 + 9 业务表）；本脚本可安全重复执行。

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
