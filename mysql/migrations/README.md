# MySQL 增量迁移规范

本目录用于存放 `wisp-deploy` 纳管的 MySQL 8.4 **已有数据卷**增量迁移脚本与执行说明。部署与升级总览见 [`../../README.md`](../../README.md)，变更历史见 [`../../CHANGELOG.md`](../../CHANGELOG.md)。

---

## 1. 基线脚本与增量迁移边界

- `../init/001-agent-core-schema.sql`（逐字对齐 `agent-core` `schema/mysql.sql`，保留 `utf8mb4_bin` 排序规则）与 `../init/002-wisp-schema.sql`（11 张 `wisp_*` 业务表，共 16 张表，含 `wisp_employee_pins`、`wisp_events`、`wisp_event_items`、`wisp_event_edges`、`wisp_external_references`、`wisp_chat_turn_citations`、Guidance Box 版 `wisp_guidance_notes`、20 列文件系统轻索引版 `wisp_work_notes` 与含 10 个标准 PDF 渲染件元数据列的 `wisp_artifacts`）**仅在 `mysql-data` 命名卷首次为空初始化时自动执行**，严禁当作升级脚本在已有库上重复自动覆盖。
- 已有数据卷的表结构、索引或字段演进必须沉淀在本目录中并由运维显式执行。
  - `001-add-employee-pins.sql`：为已有库幂等新增第 6 张业务表 `wisp_employee_pins`（6 位纯数字 PIN 码 HMAC-SHA256 摘要存储）。
  - `002-add-events-and-guidance-event-link.sql`：为已有库幂等新增第 7/8 张业务表 `wisp_events`、`wisp_event_items`，并通过 MySQL 8.4 动态 `INFORMATION_SCHEMA` + `PREPARE / EXECUTE / DEALLOCATE PREPARE` 为 `wisp_guidance_notes` 增量补充 `source_event_id`、`idempotency_key` 及对应索引（`idx_wisp_guidance_source_event`、`uk_wisp_guidance_idem`），升级后共 13 张表。
  - `003-add-event-edges.sql`：为已有库幂等新增第 9 张业务表 `wisp_event_edges`（事件因果有向无环图显式边表，支撑分支贴点、回传、合流与跨人口头转交凭据校验），升级后共 14 张表（5 框架表 + 9 业务表）。
  - `004-artifact-visibility-and-relay-artifacts.sql`：废除 `wisp_artifacts.approval_status` 与旧索引 `idx_wisp_artifacts_approval`，切换为 `visibility`（默认 `'private'`，旧 `'approved'` 映射回填为 `'shareable'`）并建 `idx_wisp_artifacts_public (visibility, withdrawn_at, employee_id, updated_at)`；同时为 `wisp_relays` 增量补充 `cited_artifact_ids_json JSON NULL` 并回填 `JSON_ARRAY()`（全程动态 SQL 判断，可幂等重跑）。
  - `005-citations-and-public-notes.sql`：为 `wisp_work_notes` 补充公开检索索引 `idx_wisp_work_notes_public`，并新增第 10/11 张轻量指针表 `wisp_external_references` 与 `wisp_chat_turn_citations`（升级后共 16 张表）。
  - `006-employee-avatars.sql`：历史迁移（保留序列连续）：在 `wisp_employees.status` 后幂等追加 `avatar_storage_uri`、`avatar_mime_type`、`avatar_updated_at` 3 列。
  - `007-guidance-box.sql`：将 `wisp_guidance_notes` 升级为 5 状态机（默认 `'pending'`，旧态 `active/consumed/dismissed` 自动映射为 `pending/done/failed`），按序追加 11 个任务箱调度/进展列与 3 个复合索引并幂等回填 `next_remind_at`、`progress_notes_json`（总表数保持 16 张）。
  - `008-drop-employee-avatars.sql`：取消用户头像功能，幂等检测并移除 `wisp_employees` 的 `avatar_updated_at`、`avatar_mime_type`、`avatar_storage_uri` 3 列（可安全重复执行 2 次及以上，总表数保持 16 张，不影响后台 `frozen_avatar` 冻结分身）。
  - `009-work-notes-filesystem.sql`：将 `wisp_work_notes` 升级为文件系统元数据索引表，幂等新增 `relative_path`（先回填占位路径 `legacy/<note_id>.md` 再去默认值）、生成列 `active_path`、`title`、`description`、`sha256`、`size_bytes`、`line_count` 与唯一约束 `uq_work_notes_emp_active_path (employee_id, active_path)`，并在移除旧 `content` 列前将存量行元数据回填完毕（可安全重复执行 2 次及以上，总表数保持 16 张；**暂未在实机业务库 `wisp` 自动执行**）。升级已有数据卷前必须先停写、双备份（MySQL + `backend-data`），先在 `content` 移除前导出并校验存量正文落盘至 `/workspace/data/work_notes/<employee_id>/legacy/<note_id>.md`，再执行 `009`（严禁先执行 `009` 再导出正文；详见 [`../../CHANGELOG.md`](../../CHANGELOG.md)）。
  - `010-artifact-rendered-pdf.sql`：为 `wisp_artifacts` 在 `visibility` 与 `withdrawn_at` 之间通过 MySQL 8.4 动态 `INFORMATION_SCHEMA.COLUMNS` + `PREPARE / EXECUTE / DEALLOCATE PREPARE` 按精确 `AFTER` 顺序幂等追加 10 个标准 PDF 渲染件元数据列（`render_status`、`rendered_storage_uri`、`rendered_mime_type`、`rendered_size_bytes`、`rendered_sha256`、`rendered_page_count`、`render_workflow_id`、`render_gap_id`、`render_error_code`、`rendered_at`），可安全重复执行 2 次及以上，总表数保持 16 张；**暂未在实机业务库 `wisp` 自动执行**（须在验收通过后按备份前置原则显式执行）。

---

## 2. 增量迁移执行原则

1. **命名规范**：按递增序号与小写 kebab-case 命名，例如 `003-add-guidance-index.sql`。
2. **备份前置**：对已有数据卷执行任何迁移前，先完成 `mysqldump` 逻辑备份或命名卷快照，并记录迁移前后的 deploy、后端与前端三方提交号。
3. **显式幂等与回滚说明**：变更脚本需明确前置条件、验证查询（如 `SHOW CREATE TABLE` / `SHOW INDEX`）与安全回滚方案；严禁在生产库直接 `DROP TABLE` 清空台账。
4. **同步记录**：每次新增或执行迁移后，必须同步追加 [`../../CHANGELOG.md`](../../CHANGELOG.md)；严禁在脚本或文档中写入任何真实密码。
