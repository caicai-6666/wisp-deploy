-- 已有数据卷幂等增量迁移：公开工作笔记复合索引、他人引用专区指针表与对话轮次引用指针表
-- 适用版本：MySQL 8.4 LTS（与 wisp-deploy/mysql/init/002-wisp-schema.sql 及 wisp-mysql-schema.md 严格一致）
-- 幂等保障：索引变更经 INFORMATION_SCHEMA + PREPARE/EXECUTE/DEALLOCATE 动态判断，建表使用 IF NOT EXISTS，可安全重复执行 2 次及以上。

-- 1. wisp_work_notes 若缺 idx_wisp_work_notes_public，新增全公司公开工作笔记检索复合索引
SET @has_work_notes_public_idx := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wisp_work_notes'
      AND INDEX_NAME = 'idx_wisp_work_notes_public'
);
SET @sql_add_work_notes_public_idx := IF(
    @has_work_notes_public_idx = 0,
    'ALTER TABLE wisp_work_notes ADD KEY idx_wisp_work_notes_public (visibility, withdrawn_at, employee_id, updated_at)',
    'DO 0'
);
PREPARE stmt FROM @sql_add_work_notes_public_idx;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 新增第 10 张业务表：wisp_external_references（仅存轻量指针，严禁保存正文或标题快照）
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

-- 3. 新增第 11 张业务表：wisp_chat_turn_citations（仅存轻量指针，严禁保存正文或标题快照）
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
