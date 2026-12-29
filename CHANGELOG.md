# 版本升级与变更记录

本文件独立记录 `灵犀（Wisp）`（`wisp`）deploy 仓库的历次版本变更、关联组件提交号、配置增量与数据卷迁移前置步骤。日常部署操作请查阅 [`README.md`](README.md)。

---

## 记录规范

每次生产升级或架构调整必须补充一条记录，至少包含：

1. **三方版本对齐**：deploy 提交号、后端源码提交号、前端源码提交号及各服务镜像 ID。
2. **环境变量增量**：明确新增、变更或废弃的 `.env` 键名（只写键名与含义，严禁记录真实密钥）。
3. **数据卷迁移前置动作**：明确已有数据卷在升级前是否需要执行 `<infra>/migrations/` 迁移脚本或备份操作。
4. **回滚提示**：说明若回滚需恢复的镜像标签或配置回退项。

---

## 变更历史

### [T-023 三仓首次同步基线发布（Redis / Temporal / 迁移 001–010 / Forge 与原件自动转 PDF / 匠擎 VI 前端工作台）] - 2026-12-29

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：**本次提交**（前序基线 `86326ea`；本提交仅同步编排配置、迁移脚本与文档，严禁在同一提交内伪造自身哈希，实际提交号以 Git 历史与交付报告为准）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：`e2047da`（完整提交号：`e2047da2b74158476e25ba73349dcdba4aa1f90d`，前序基线 `f985bc6`）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`34d387c`（完整提交号：`34d387c9ad843bf998b39f84c5a7e397c30ff60b`，前序基线 `0151bc9`）
  - 隔离验证构建的临时镜像 ID（独立 `:tmp` 标签构建校验后均已清理，未替换任何既有镜像）：
    - 后端临时镜像（`t23-be-check:tmp`）：`a1c4eea1b54e`（`sha256:a1c4eea1b54efa3305694bf2d104dbb3d3c68cefd93893d6eac4dcdef84f41cb`）
    - 前端临时镜像（`t23-fe-check:tmp`）：`6eb82af981f0`（`sha256:6eb82af981f05aabe84cd374b0f7c5765d09b1549b7bac7ce248697be2abdf90`）
    - 基础设施临时镜像：`t23-mysql-check:tmp`（`04eb8a0ea24d` / `sha256:04eb8a0ea24d7d38a0e36b2415d7e32d74df1b299cf942ae22687dfe14e1d210`）、`t23-redis-check:tmp`（`26a1453c2d82` / `sha256:26a1453c2d8215ed4f1f07b3071143b9ca2250254d553fef2583eb8fe10857d7`）、`t23-temporal-check:tmp`（`db3b3a3dad71` / `sha256:db3b3a3dad71506c1dd34083066e83343826e298bfdd2b4eb03a8865c653a975`）、`t23-neo4j-check:tmp`（`745b74984831` / `sha256:745b74984831861c18925ab035c3ab5d96d1465ebca0d3700d3acaf707facdd7`）
  - 既有本机常驻开发镜像（保持原样未替换）：`wisp-mysql:8.4`（`1d03e9dd8837`）、`wisp-redis:7-alpine`（`f3a8f0e503d8`）、`wisp-temporal:1.11.0`（`958e8e542aed`）、`wisp-neo4j:5.26-community`（`996e8cb7d028`）
- **变更内容**：
  - 整合下方 `001`–`010` 全部阶段变更（含最新 `T-056` 上传原件自动转标准 PDF 视觉阅读与 Forge 双入口）并完成三仓 `main` 首次双远端（个人 `origin` + 公司 `upstream`）同步提交与推送：部署仓齐备 `redis/`、`temporal/`、`mysql/migrations/001`–`010` 与 16 表初始化基线（5 框架表 + 11 业务表），`.env.example`（132 键）与 `docker-compose.yaml`（132 处引用、`backend.environment` 112 项显式映射、全服务禁 `env_file` 且 `MYSQL_ROOT_PASSWORD` 仅注入 `mysql`）1:1 对齐；前端仓同步落地匠擎 VI 暖黑曜火苗工作台、可插拔登录、单端唯一会话与语音取票流程。
  - **操作边界说明**：本次仅完成三仓代码与部署编排的 Git 提交及双远端普通推送，**未在实机业务库自动执行迁移，未执行生产部署，未发布制品或创建标签，未创建 `wisp-deploy/.env`**。
- **环境变量变更**：
  - 相对前序基线 `86326ea` 累计新增 `REDIS_*`、`AUTH_*`、`DINGTALK_*`、`FEISHU_*`、`TEMPORAL_*`、`RELAY_MINER_*`、`ENTRANCE_PASS_FILE`、`LLM_ENTRANCE_PASS_FILE`、`LLM_MAX_COMPLETION_TOKENS`、`HY_MEMORY_ENTRANCE_PASS_FILE`、`HY_MEMORY_LLM_PROTOCOL`、`HY_MEMORY_LLM_ENABLE_THINKING`、`HY_MEMORY_EMBEDDING_SEND_DIMENSIONS`、`VOICE_ENTRANCE_PASS_FILE`、`WISP_GUIDANCE_*`、`WISP_WORK_NOTE_*`、`WISP_MCP_CONCH_*`、`WISP_ARTIFACT_AUTO_CONVERT_ENABLED`、`WISP_ARTIFACT_CONVERT_SYNC_WAIT_SECONDS`、`WISP_ARTIFACT_CONVERT_ALLOW_SENSITIVE`；更新默认值 `LLM_CONTEXT_WINDOW_TOKENS=1000000` 及 `WISP_MCP_CONCH_BASE_URL` 默认前缀对齐 `/artisan-engine/forge`；废弃并移除 `WISP_APPROVER_AUTH_SUBJECTS`、`WISP_AVATAR_MAX_UPLOAD_BYTES`（明细见下方各阶段记录）。所有密钥/口令/通行证路径在 `.env.example` 中严格留空，升级本机/生产环境须人工向既有 `.env` 增量补键（严禁覆盖既有 `.env`）。
- **已有数据卷迁移前置步骤**：
  - **当前仅代码推送，未在实机业务库自动执行迁移。** 对已有数据卷升级时必须严格按以下顺序手工执行（**严禁执行 `docker compose down --volumes`**）：
    1. **停写**：停止 `backend` 及全部后台写入 Worker，确保迁移期间无并发写入。
    2. **双备份**：同步完成 MySQL 逻辑备份（`mysqldump`）与 `backend-data` 命名卷备份。
    3. **补齐前序迁移（如尚未执行）**：按序幂等执行 `mysql/migrations/001-add-employee-pins.sql` 至 `008-drop-employee-avatars.sql`（`006` 引入的头像 3 列已由 `008` 移除）。
    4. **先导出既有 `wisp_work_notes.content` 正文，再执行 `009-work-notes-filesystem.sql`**：在移除 `content` 列前，先将存量未撤回笔记的 `content` 导出至 `/workspace/data/work_notes/<employee_id>/legacy/<note_id>.md` 并校验文件存在性、字节数与 `SHA-256`；确认落盘无误后再执行 `mysql/migrations/009-work-notes-filesystem.sql`（**严禁先执行 `009` 再导出正文**）。
    5. **按序执行 `010-artifact-rendered-pdf.sql`**：在 `009` 校验通过后再执行 `mysql/migrations/010-artifact-rendered-pdf.sql`，核验总表数保持 16 张、`wisp_work_notes`（20 列）与 `wisp_artifacts`（追加 10 个渲染元数据列）结构无误后启动新版后端。
- **隔离验证范围**：
  - **后端（`wisp-be@e2047da`）**：一次性隔离 MySQL/Redis + 合成凭据 + 随机回环端口串行执行 `.venv/bin/python -m pytest -q` 通过（**`200 passed, 0 failed, 0 skipped`**）、`.venv/bin/python -m pip check` 通过（`No broken requirements found.`）；构建临时镜像 `t23-be-check:tmp`（`a1c4eea1b54e`）并完成零 `.env` 离线导入冒烟（`agent_core`、`fitz`、`PIL`、`app.main` 输出 `BE_IMG_IMPORT_OK`）后已清理。
  - **前端（`wisp-fe@34d387c`）**：`npm test` 通过（**`170 pass / 0 fail / 0 skipped`**）；`npm run build` 成功（140 modules，`dist/assets/` 产出 37 个带内容哈希资源，0 个 `.map`）；临时镜像 `t23-fe-check:tmp`（`6eb82af981f0`）在随机回环端口实测 Nginx 静态资源响应头通过（带哈希 JS/CSS 返回 `200` + `Content-Encoding: gzip` + `Vary: Accept-Encoding` + `Cache-Control: public, max-age=31536000, immutable`；HTML 入口返回 `200` + `Cache-Control: no-cache`；缺失静态资源返回 `404`；API/SSE/WS 块 `gzip off; proxy_buffering off; proxy_cache off;`）后已清理。通用 `check_ae_style.py src` 退出码 `1`（44 处色板外颜色 + 14 条圆角警告）：44 处色板外颜色全部位于 `T-039` 获批的暖黑曜与火苗 3 份文件（`src/styles/wisp.css` 16、`src/components/WispFlame.vue` 7、`src/services/flame/painters.js` 21），14 条圆角警告属既有组件/样式，本次按规范如实保留与报告现状。
  - **部署编排（`wisp-deploy`）**：使用隔离合成环境文件与平级源码路径（`BACKEND_SOURCE=../wisp-be`、`FRONTEND_SOURCE=../wisp-fe`）执行 `docker compose config --quiet` 正向通过（exit 0）及 5 项必填密钥（`MYSQL_ROOT_PASSWORD`、`MYSQL_PASSWORD`、`REDIS_PASSWORD`、`AUTH_SECRET_KEY`、`NEO4J_PASSWORD`）逐项缺失反向校验全部拦截（exit 1）；4 个基础设施自定义临时镜像（`04eb8a0ea24d`、`26a1453c2d82`、`db3b3a3dad71`、`745b74984831`）全部构建通过并清理；全量 Markdown 相对链接与 `#anchor` 扫描 0 错误，`wisp-deploy/.env` 核实不存在。
- **回滚注意事项**：
  - **严禁执行 `docker compose down --volumes`**，保持全部持久化命名卷（`mysql-data`、`redis-data`、`neo4j-data`、`neo4j-logs`、`temporal-data`、`backend-data`）不变。
  - `007` 与 `009` 迁移涉及状态机改写与移除 `wisp_work_notes.content` 列，严禁仅切回旧版后端镜像；若实机已执行迁移需回退至迁移前版本，须停写后从迁移前 MySQL 逻辑备份与 `backend-data` 命名卷备份恢复，再切换至对应提交/镜像标签与 `.env` 配置；局部关闭 Forge 或原件自动转 PDF 可仅在 `.env` 置 `WISP_ARTIFACT_AUTO_CONVERT_ENABLED=false` / `WISP_MCP_CONCH_ENABLED=false` 并重建 `backend` 容器，严禁在生产库直接 `DROP TABLE`。

### [上传原件自动转标准 PDF 视觉阅读（010 迁移）与匠擎工坊 Forge 双入口同步（T-056）] - 2026-12-29

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交；**本次无新镜像构建**）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；`T-056` 锁定依赖 `agent-core[mysql,hy-memory,pdf]@bf7b6e25b5a077588337bac92123ad2eae344a75` 补齐 `pymupdf`/`Pillow` 视觉阅读依赖、新增双轨原件存储 `DATA_DIR/artifacts_rendered/` 与 `POST /artifacts/upload` 经 `artisan_conch`（`caller_app="wisp-ingest"`）自动转标准 PDF 管线、注册前台 `view_artifact_pdf`（`PDFViewer` + `FoldableToolContent` + `CachePool` 实时鉴权）、默认网关前缀对齐 `/artisan-engine/forge` 并同步装配静默 `report_user_need`；前台业务工具为 3 组 16 个，主视图默认 29 静态 + 1 动态 = 30 函数 / 开启 Forge 双工具时 31 静态 + 1 动态 = 32 函数；受限评估保持 3 定制 + `finish_task` = 4、冻结分身保持 7/11 与矿工只读 6/10，均不装配 `view_artifact_pdf`/`artisan_conch`/`report_user_need`）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动；原件与渲染件共享同一 `artifact_id`，`GET /artifacts/{id}/download` 与 `finish_task(ui_action="show_artifact")` 100% 恒发原件）
- **变更内容**：
  - 新增幂等增量迁移脚本 `mysql/migrations/010-artifact-rendered-pdf.sql`（**暂未在实机业务库 `wisp` 自动执行**，总表数保持 16 张）：通过 MySQL 8.4 动态 `INFORMATION_SCHEMA.COLUMNS` + `PREPARE / EXECUTE / DEALLOCATE PREPARE` 在 `wisp_artifacts` 的 `visibility` 与 `withdrawn_at` 之间按精确 `AFTER` 顺序幂等追加 10 个渲染元数据列（`render_status` 默认 `'skipped'`、`rendered_storage_uri`、`rendered_mime_type`、`rendered_size_bytes`、`rendered_sha256`、`rendered_page_count`、`render_workflow_id`、`render_gap_id`、`render_error_code`、`rendered_at`），可安全重复执行 2 次及以上。
  - 同步 `mysql/init/002-wisp-schema.sql`、`mysql/migrations/README.md`、`.env.example`、`docker-compose.yaml`（`services.backend.environment` 将 `WISP_MCP_CONCH_BASE_URL` 默认前缀对齐 `/artisan-engine/forge` 并追加 3 个非密钥 `WISP_ARTIFACT_*` 键，Forge 与原件自动转换显式映射由 7 项增至 10 项；继续严禁 `env_file`，确保 `MYSQL_ROOT_PASSWORD` 仅注入 `mysql` 容器）与 `README.md`；**本次无新镜像构建、未创建 `wisp-deploy/.env`**。
- **环境变量变更**：
  - **默认值变更（非密钥）**：`WISP_MCP_CONCH_BASE_URL` 默认前缀更新为匠擎工坊 Forge（部署容器 `http://host.docker.internal:11100/artisan-engine/mcp` → `http://host.docker.internal:11100/artisan-engine/forge`；后端本地开发模板 `http://127.0.0.1:11100/artisan-engine/mcp` → `http://127.0.0.1:11100/artisan-engine/forge`；既有 `.env` 显式配置仍可覆写兼容）。
  - **新增键（均非密钥）**：`WISP_ARTIFACT_AUTO_CONVERT_ENABLED`（默认 `false`，开启为 `true` 时必须同时启用 `WISP_MCP_CONCH_ENABLED=true`）、`WISP_ARTIFACT_CONVERT_SYNC_WAIT_SECONDS`（默认 `15`，允许范围 `(0, 300]`，超时转进程内受控后台续接）、`WISP_ARTIFACT_CONVERT_ALLOW_SENSITIVE`（默认 `false`，默认阻断 `sensitivity_level == "sensitive"` 原件自动外发转换）。
- **已有数据卷迁移前置步骤**：
  - **暂未在实机业务库 `wisp` 自动执行 `010-artifact-rendered-pdf.sql`（及前序 `009-work-notes-filesystem.sql`）。** 升级已有数据卷前必须按以下顺序执行（**严禁执行 `docker compose down --volumes`**）：
    1. **停写**：停止 `backend` 及后台写入 Worker，确保迁移期间无并发写入。
    2. **双备份**：同时完成 MySQL 逻辑备份（`mysqldump`）与 `backend-data` 命名卷备份。
    3. **按序在 `009` 之后执行 `010-artifact-rendered-pdf.sql`**：若尚未升级 `009`，须严格按下方 `009` 条目先导出并校验存量笔记正文落盘后执行 `009-work-notes-filesystem.sql`，再显式执行 `mysql/migrations/010-artifact-rendered-pdf.sql`（脚本可幂等重跑 2 次及以上）。
    4. **结构与配置核验**：核验 `SHOW CREATE TABLE wisp_artifacts` 在 `visibility` 与 `withdrawn_at` 之间已包含全部 10 个渲染元数据列且总表数保持 16 张；人工增量同步本机 `.env` 中的 `WISP_MCP_CONCH_BASE_URL` 与 3 个新增键（严禁覆盖既有 `.env`）。
    5. **启动新版后端**：确认核验通过后再启动新版后端；渲染 PDF 将惰性落盘于既有 `backend-data` 命名卷下的 `/workspace/data/artifacts_rendered/<employee_id>/<artifact_id>.pdf`（原件继续恒存 `/workspace/data/artifacts/`）。
- **回滚注意事项**：
  - **保持全部命名卷不变（严禁执行 `docker compose down --volumes`）**：`010` 仅幂等追加带默认值/可空列且不改写原件，但若与 `009` 一并升级且需回退至 `009` 前版本，须停写后从迁移前 MySQL 与 `backend-data` 备份恢复。
  - 若仅需停用自动转换或 Forge 双入口，无需回滚表结构，在 `.env` 置 `WISP_ARTIFACT_AUTO_CONVERT_ENABLED=false`（或 `WISP_MCP_CONCH_ENABLED=false`）并执行 `docker compose up -d --no-deps --force-recreate backend` 即可降级；完全回退时切换源码/deploy 至目标提交或已记录镜像标签并同步回退对应 `.env` 键，严禁在生产库直接 `DROP TABLE` 或 `docker compose down --volumes`。

### [个人 Markdown 工作笔记文件系统迁移（009 迁移）与策略键同步] - 2026-12-29

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交；**本次无新镜像构建**）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；工作笔记正文单一事实来源迁至 `DATA_DIR/work_notes/<employee_id>/<relative_path>`，MySQL `wisp_work_notes` 升级为 20 列轻索引表；前台工具演进为 3 组 15 个、主视图默认 28 静态 + 1 动态 = 29 函数 / 开启 MCP 29 静态 + 1 动态 = 30 函数）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
- **变更内容**：
  - 新增幂等增量迁移脚本 `mysql/migrations/009-work-notes-filesystem.sql`（**暂未在实机业务库 `wisp` 自动执行**，总表数保持 16 张）：`wisp_work_notes` 幂等新增 `relative_path`（存量先回填占位路径 `legacy/<note_id>.md`）、`active_path`（`STORED` 生成列 + 唯一约束 `uq_work_notes_emp_active_path (employee_id, active_path)`）、`title`、`description`、`sha256`、`size_bytes`、`line_count`，在移除旧 `content` 大字段列前完成存量行元数据回填（共 20 列，可安全重复执行 2 次及以上）。
  - 同步 `mysql/init/002-wisp-schema.sql`、`mysql/migrations/README.md`、`.env.example`、`docker-compose.yaml`（`services.backend.environment` 显式透传 3 个非密钥 `WISP_WORK_NOTE_*` 策略键，`WISP_*` 策略项 12 → 15；继续严禁 `env_file`，确保 `MYSQL_ROOT_PASSWORD` 仅注入 `mysql` 容器）与 `README.md`；**本次无新镜像构建、未创建 `wisp-deploy/.env`**。
- **环境变量变更**：
  - **新增键（均非密钥）**：`WISP_WORK_NOTE_MAX_BYTES`（默认 `524288`）、`WISP_WORK_NOTE_READ_MAX_LINES`（默认 `200`）、`WISP_WORK_NOTE_MAX_FILES_PER_EMPLOYEE`（默认 `500`）。
- **已有数据卷迁移前置步骤**：
  - **暂未在实机业务库 `wisp` 自动执行 `009-work-notes-filesystem.sql`。** 升级已有数据卷前必须按以下严格顺序执行（**严禁先执行 `009`（`DROP content`）再导出正文**，否则旧 `content` 列移除后将导致存量正文丢失/不可读；**严禁执行 `docker compose down --volumes`**）：
    1. **停写**：停止 `backend` 及后台写入 Worker，确保迁移期间无并发写入。
    2. **双备份**：同时完成 MySQL 逻辑备份与 `backend-data` 命名卷备份。
    3. **先导出并校验存量正文落盘**：在执行 `009` **之前**、`content` 列仍在库内时，将未撤回存量记录的 `content` 导出至 `/workspace/data/work_notes/<employee_id>/legacy/<note_id>.md`，逐文件校验存在性、字节数与 `SHA-256`，确认属主/权限合规且无异常。
    4. **再执行 `mysql/migrations/009-work-notes-filesystem.sql`**：脚本可幂等重跑 2 次及以上；执行后核验 `wisp_work_notes` 为 20 列、已移除 `content` 列、存在 `uq_work_notes_emp_active_path` 索引、总表数保持 16 张，并抽检盘上文件与库内 `sha256` / `size_bytes` 一致。
    5. **启动新版后端**：确认核验通过后再启动新版后端服务。
- **回滚注意事项**：
  - **严禁仅回退旧镜像**：`009` 迁移会移除旧 `content` 大字段列，旧版镜像直接读写该列将失败；安全回滚须保留全部命名卷（严禁 `docker compose down --volumes`），停写后从 `009` 前的 MySQL 逻辑备份恢复（如涉及盘上变更则结合 `009` 前 `backend-data` 备份评估），再切换回旧版镜像与配置。

### [外部通用能力 MCP 网关（artisan_conch）配置同步] - 2026-12-29

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交；**本次无新镜像构建**）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；`T-053` 接入 `McpConchSettings`、`McpConchClient` 与前台 `artisan_conch` 工具并将 `httpx>=0.27,<1` 移入正式运行时依赖；`agent-core` 依赖基线 `bf7b6e2`）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
- **变更内容**：
  - `docker-compose.yaml` 在 `services.backend.environment` 显式映射 7 项非密钥 `WISP_MCP_CONCH_*` 键（继续严禁 `env_file`，确保 `MYSQL_ROOT_PASSWORD` 仅注入 `mysql` 容器）；**本次无新镜像构建、未创建 `wisp-deploy/.env`**。
  - 同步 `.env.example` 与 `README.md`（说明 `host.docker.internal` 容器内默认地址、默认关闭不阻断 `/health`、`httpx` 提升为正式运行时依赖）。
- **环境变量变更**：
  - **新增键（均非密钥）**：`WISP_MCP_CONCH_ENABLED`（默认 `false`）、`WISP_MCP_CONCH_BASE_URL`（部署容器默认 `http://host.docker.internal:11100/artisan-engine/mcp`；后端本地开发模板 `wisp-be/.env.example` 默认 `http://127.0.0.1:11100/artisan-engine/mcp`）、`WISP_MCP_CONCH_FILES_BASE_URL`（默认留空，自动推导 `{WISP_MCP_CONCH_BASE_URL}/files`）、`WISP_MCP_CONCH_TIMEOUT_SECONDS`（默认 `75`，范围 `5..600`）、`WISP_MCP_CONCH_CALLER_APP`（默认 `wisp`）、`WISP_MCP_CONCH_ALLOW_SENSITIVE_ARTIFACTS`（默认 `false`，默认阻断敏感原件外发）、`WISP_MCP_CONCH_MAX_OUTPUT_FILES`（默认 `10`，范围 `1..50`）。
- **已有数据卷迁移前置步骤**：
  - 无表结构或数据卷变更（网关产出文件自动入库复用既有 `wisp_artifacts` 与 `backend-data` 命名卷）；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - `WISP_MCP_CONCH_ENABLED=false` 默认零网络开销且不阻断 `/health`；回滚保留全部命名卷不变。

### [取消用户头像功能与移除 wisp_employees 头像列（008 迁移）] - 2026-12-28

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；下线 `PUT/GET/DELETE /me/avatar`、`GET /employees/{employee_id}/avatar`，移除头像服务、名片头像字段与 `WISP_AVATAR_MAX_UPLOAD_BYTES`；后台 `frozen_avatar` 冻结分身完整保留）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动，由 `T-041` 并行处理）
- **变更内容**：
  - 新增幂等增量迁移脚本 `mysql/migrations/008-drop-employee-avatars.sql`，保留历史 `006-employee-avatars.sql` 维持 `001`–`008` 序列连续；动态检测并移除 `wisp_employees` 的 `avatar_updated_at`、`avatar_mime_type`、`avatar_storage_uri` 3 列（总表数保持 16 张）。
  - 同步 `mysql/init/002-wisp-schema.sql`、`mysql/migrations/README.md`、`.env.example`、`docker-compose.yaml`（`backend.environment` 策略项 13 → 12）与 `README.md`（同步 16 表与 `005`–`008` 迁移目录说明）。
- **环境变量变更**：
  - **废弃并移除**：`WISP_AVATAR_MAX_UPLOAD_BYTES`。
- **已有数据卷迁移前置步骤**：
  - 备份 MySQL 后显式执行 `mysql/migrations/008-drop-employee-avatars.sql`（幂等可重跑 2 次），核验 `wisp_employees` 已无 3 个头像列且 16 表齐全；如宿主机持久卷内存在历史 `DATA_DIR/avatars/` 目录可按运维策略离线备份后清理；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 若需回滚至带头像字段的旧版后端，先保持命名卷不变（严禁 `docker compose down --volumes`），停写后重新执行历史迁移 `mysql/migrations/006-employee-avatars.sql` 幂等补回 3 个可空列（或从 `008` 前备份恢复），再切换回旧版镜像与配置。

### [Guidance Box 任务箱升级与原生 system_guidance 接入（007 迁移）] - 2026-12-28

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；落地 5 状态机 Guidance Box、静默工具 `update_guidance_note`、`RequestGuidance` 方案 A 对话内 Top-K 限流提醒、自动巡检与 CLI `run-guidance-patrol`，以及 `ToolGuidance` / `retry_guidance` 全量接入）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
- **变更内容**：
  - 新增幂等增量迁移脚本 `mysql/migrations/007-guidance-box.sql`，升级 `wisp_guidance_notes` 为 5 状态机（默认 `'pending'`，旧态 `active/consumed/dismissed` 映射回填 `pending/done/failed`），按序追加 11 个任务箱调度/进展列与 3 个复合索引并回填 `next_remind_at`、`progress_notes_json`（总表数保持 16 张）。
  - 同步 `mysql/init/002-wisp-schema.sql`、`mysql/migrations/README.md`（补齐 `005`/`006`/`007` 说明）、`.env.example` 与 `docker-compose.yaml`（`backend.environment` 显式映射 5 个新非敏感键，继续严格隔离 `MYSQL_ROOT_PASSWORD`，无 `wisp-deploy/.env`）。
- **环境变量变更**：
  - **新增键（均非密钥）**：`WISP_GUIDANCE_INJECT_MAX_PER_TURN`（默认 `2`）、`WISP_GUIDANCE_DEFAULT_REMIND_INTERVAL_HOURS`（默认 `12`）、`WISP_GUIDANCE_DEFAULT_MAX_REMINDERS`（默认 `3`）、`WISP_GUIDANCE_PATROL_ENABLED`（默认 `false`）、`WISP_GUIDANCE_PATROL_INTERVAL_SECONDS`（默认 `300`）。
- **已有数据卷迁移前置步骤**：
  - 备份 MySQL 后显式执行 `mysql/migrations/007-guidance-box.sql`（幂等可重跑 2 次），确认 `wisp_guidance_notes` 5 态默认值与 11 新列、3 新索引就位；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - **严禁仅回退旧镜像**：`007` 迁移已将 `status` 默认值改为 `'pending'` 并将存量旧态改写为 `pending / done / failed`；旧版后端镜像仅查询 `status = 'active'`，直接回退镜像会导致迁移后及新增的 Guidance Box 任务不可读。
  - 安全回滚须保留全部命名卷（严禁 `docker compose down --volumes`），停写后任选其一：(1) 恢复 `007` 前的 MySQL 逻辑备份；(2) 若需保留 `007` 后新增/更新记录，先导出备份 `wisp_guidance_notes` 新增列与进展记录，再执行经验证的兼容性状态回退（`pending / in_progress → active`、`done → consumed`、`failed / expired → dismissed`，并恢复列默认值 `'active'`），最后切换回前版本镜像与配置（默认 `WISP_GUIDANCE_PATROL_ENABLED=false`）。

### [统一接入 Entrance（1M 默认窗口 + 16K 上限 + 通行证路径模板 + 三档思考）] - 2026-12-28

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；升级 `agent-core@06880fa`、`presence-be@ae982ba`，落地 `ENTRANCE_PASS_FILE` 零明文加载、`LLMSettings` 默认 `1000000`/`16000`、Entrance/通行证模式严格 `deepseek-flash` 白名单与 `hide_input_in_errors=True` 防线、无状态三档 `thinking_effort` 双通道、`hy-memory` 宿主日志脱敏与 `presence` 共享 `Door`）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
- **变更内容**：
  - `docker-compose.yaml` 与 `.env.example` 显式同步 Entrance 通行证路径、`LLM_MAX_COMPLETION_TOKENS`、`HY_MEMORY_*` 协议与维度开关，默认 `LLM_CONTEXT_WINDOW_TOKENS` 升级为 `1000000`；`backend.volumes` 补充只读 `0600` 通行证挂载注释（严禁写死宿主个人路径或入库密钥）；继续保持无 `backend.env_file`、隔离 `MYSQL_ROOT_PASSWORD`、无 `wisp-deploy/.env` 与 `RELAY_MINER_ENABLED=false`。
  - 同步 `README.md`。
- **环境变量变更**：
  - **新增键（均非密钥）**：`ENTRANCE_PASS_FILE`、`LLM_ENTRANCE_PASS_FILE`、`LLM_MAX_COMPLETION_TOKENS`（默认 `16000`）、`HY_MEMORY_ENTRANCE_PASS_FILE`、`HY_MEMORY_LLM_PROTOCOL`（默认 `vllm`）、`HY_MEMORY_LLM_ENABLE_THINKING`（默认 `true`）、`HY_MEMORY_EMBEDDING_SEND_DIMENSIONS`（默认 `false`）、`VOICE_ENTRANCE_PASS_FILE`。
  - **默认值变更**：`LLM_CONTEXT_WINDOW_TOKENS` 默认值 `131072` → `1000000`。
- **已有数据卷迁移前置步骤**：
  - 无表结构或数据卷变更（无状态三档思考强度零落库、不改 `/me`）；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 回滚保留全部命名卷不变，仅恢复代码/镜像标签与相应 `.env` 键即可。

### [公开工作笔记检索索引与双引用轻量指针表（005 迁移）及历史头像列（006 迁移）] - 2026-12-28

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；新增第 10/11 张业务表 `wisp_external_references`、`wisp_chat_turn_citations` 与 `wisp_work_notes` 公开检索索引 `idx_wisp_work_notes_public`；历史 `006-employee-avatars.sql` 引入的头像 3 列随后已由 `008-drop-employee-avatars.sql` 取消并移除）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
- **变更内容**：
  - 新增幂等增量迁移脚本 `mysql/migrations/005-citations-and-public-notes.sql`：为 `wisp_work_notes` 幂等补充 `idx_wisp_work_notes_public (visibility, withdrawn_at, employee_id, updated_at)`，并新增第 10/11 张轻量指针表 `wisp_external_references` 与 `wisp_chat_turn_citations`（总表数由 14 张增至 16 张 = 5 框架表 + 11 业务表）。
  - 保留历史迁移脚本 `mysql/migrations/006-employee-avatars.sql`（维持 `001`–`010` 序号连续；对应 `wisp_employees` 头像 3 列已由上方 `008-drop-employee-avatars.sql` 移除，从 `004` 直升当前版本时按序执行 `005` → `007` → `008` 或完整执行 `005`–`008` 均可幂等到达一致终态）。
  - 同步 `mysql/init/002-wisp-schema.sql` 至 11 张业务表（共 16 张表）。
- **环境变量变更**：
  - 无新增、变更或废弃环境变量（`006` 曾引入的 `WISP_AVATAR_MAX_UPLOAD_BYTES` 已于 `008` 移除）。
- **已有数据卷迁移前置步骤**：
  - 备份 MySQL 后显式执行 `mysql/migrations/005-citations-and-public-notes.sql`（可幂等重跑 2 次及以上），核验 16 张表与 `idx_wisp_work_notes_public` 均已就位；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 回滚时保留全部命名卷不变（严禁 `docker compose down --volumes`），仅恢复对应代码/镜像标签，严禁在生产库直接 `DROP TABLE`。

### [原件透明度（visibility）重构与协同引用原件（004 迁移）] - 2026-12-28

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；废除原件审批流与审批人白名单，落地 `private`/`shareable` 透明度、物理删除、`GET /artifacts/public`、`list_public_artifacts` 与 `cited_artifact_ids`）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
- **变更内容**：
  - 新增幂等增量迁移脚本 `mysql/migrations/004-artifact-visibility-and-relay-artifacts.sql`：`wisp_artifacts` 新增 `visibility`（旧 `approval_status='approved'` 映射回填 `'shareable'`）、移除 `approval_status` 与 `idx_wisp_artifacts_approval`、新增 `idx_wisp_artifacts_public`；`wisp_relays` 新增 `cited_artifact_ids_json JSON NULL` 并回填 `JSON_ARRAY()`。
  - 同步 `mysql/init/002-wisp-schema.sql`、`mysql/migrations/README.md` 与 `README.md`。
- **环境变量变更**：
  - **废弃并移除**：`WISP_APPROVER_AUTH_SUBJECTS`（原件审批人白名单已随审批流下线；已从 `.env.example` 与 `docker-compose.yaml` 移除）。
- **已有数据卷迁移前置步骤**：
  - 备份 MySQL 后显式执行 `mysql/migrations/004-artifact-visibility-and-relay-artifacts.sql`（幂等可重跑），确认 `wisp_artifacts.visibility`、`idx_wisp_artifacts_public` 与 `wisp_relays.cited_artifact_ids_json` 均已就位；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 回滚时保留全部命名卷不变，仅恢复代码或镜像标签；若需回退字段语义请结合迁移前备份评估，严禁直接 `DROP TABLE`。

### [事件链显式因果 DAG（第 9 表 wisp_event_edges）增量迁移] - 2026-12-28

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（基线 `86326ea`，尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（基线 `f985bc6`，尚未提交；新增 `wisp_event_edges` DAG 引擎、分支骨架注入与 6 条合理性硬门禁）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
  - Temporal 开发镜像：`wisp-temporal:1.11.0`（镜像 ID：`sha256:958e8e542aedf7079139f1f310089807de2119f271cdf97a2863b8b8a9f2ea68`）
  - MySQL 开发镜像：`wisp-mysql:8.4`（镜像 ID：`sha256:1d03e9dd88375708b6be746aad3fde1676b4157010246c93ac33c8f00cf5c8db`）
  - Redis 开发镜像：`wisp-redis:7-alpine`（镜像 ID：`sha256:f3a8f0e503d8cc1aa226855797c7a99ddb9550823ec58d4d6709dca4cfdc5ba4`）
  - Neo4j 开发镜像：`wisp-neo4j:5.26-community`（镜像 ID：`sha256:996e8cb7d028803804b62e4e3c75f27d67b725eed64ea34cc6bcc89050052728`）
- **变更内容**：
  - 新增幂等增量迁移脚本 `mysql/migrations/003-add-event-edges.sql`：创建第 9 张业务表 `wisp_event_edges`（显式因果 DAG 边表，含主键 `(event_id, parent_relay_id, child_relay_id)` 与 `idx_wisp_event_edges_child` / `idx_wisp_event_edges_parent` 索引）。
  - 同步 `mysql/init/002-wisp-schema.sql` 至 9 张业务表（共 14 张表 = 5 框架表 + 9 业务表），同步 `mysql/migrations/README.md` 与 `README.md`。
- **环境变量变更**：
  - 无新增、变更或废弃环境变量。
- **已有数据卷迁移前置步骤**：
  - 备份 MySQL 后显式执行 `mysql/migrations/003-add-event-edges.sql`（`CREATE TABLE IF NOT EXISTS` 可幂等重跑），确认 14 张表齐全且严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 回滚时保留 `mysql-data`、`redis-data`、`neo4j-data` 与 `temporal-data` 命名卷不变，仅恢复代码或镜像标签；严禁直接 `DROP TABLE` 清空台账。

### [后台交互链挖掘 Agent（relay_miner）配置同步] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（尚未提交；新增 `app/agent/relay_miner/`、`app/config/relay_miner.py` 与 CLI `run-relay-miner` / `run-temporal-worker`）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：当前未改动
- **变更内容**：
  - `docker-compose.yaml` 在 `backend.environment` 显式映射 9 项非密钥 `RELAY_MINER_*` 变量（继续无 `backend.env_file`，确保 `MYSQL_ROOT_PASSWORD` 绝不注入 `backend`）。
  - 同步 `.env.example` 与 `README.md`。
- **环境变量变更**：
  - 新增键（均为非密钥项）：`RELAY_MINER_ENABLED`（默认 `false`）、`RELAY_MINER_INTERVAL_SECONDS`、`RELAY_MINER_FRESH_GRACE_MINUTES`、`RELAY_MINER_LOOKAHEAD_HOURS`、`RELAY_MINER_MAX_EVENTS_PER_RUN`、`RELAY_MINER_MAX_TRACE_NODES`、`RELAY_MINER_MAX_TRACE_DEPTH`、`RELAY_MINER_STAGE2_ENABLED`、`RELAY_MINER_CLOSURE_CHECK_COOLDOWN_HOURS`。
- **已有数据卷迁移前置步骤**：
  - 无新增表结构变更（复用 `T-019` 的 `wisp_events` / `wisp_event_items` / `wisp_guidance_notes` 迁移与 `T-020` 的 `temporal-data` 卷）；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - `RELAY_MINER_ENABLED=false` 默认不启用定时调度；回滚保留全部命名卷不变。

### [Temporal 持久化工作流基础设施（10723/10823 · SQLite 命名卷）] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（尚未提交；接入 `temporalio 1.38.0`）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：当前未改动
  - Temporal 开发镜像：`wisp-temporal:1.11.0`（镜像 ID：`sha256:958e8e542aedf7079139f1f310089807de2119f271cdf97a2863b8b8a9f2ea68`，构建自 `temporalio/temporal:1.11.0`，Server `1.33.0` / UI `2.61.0`）
  - MySQL 开发镜像：`wisp-mysql:8.4`（镜像 ID：`sha256:1d03e9dd88375708b6be746aad3fde1676b4157010246c93ac33c8f00cf5c8db`）
  - Redis 开发镜像：`wisp-redis:7-alpine`（镜像 ID：`sha256:f3a8f0e503d8cc1aa226855797c7a99ddb9550823ec58d4d6709dca4cfdc5ba4`）
  - Neo4j 开发镜像：`wisp-neo4j:5.26-community`（镜像 ID：`sha256:996e8cb7d028803804b62e4e3c75f27d67b725eed64ea34cc6bcc89050052728`）
- **变更内容**：
  - 新增 `temporal/` 基础设施目录：`Dockerfile`（锁定 `TEMPORAL_CLI_VERSION=1.11.0`，禁 `latest`，预建并授权 `/data` 给 `temporal` 用户）与首行 `**` 白名单 `.dockerignore`（仅放行 `!Dockerfile`）。
  - `docker-compose.yaml` 新增 `temporal` 服务（禁止 `env_file`、独立 `TEMPORAL_BIND_ADDRESS`、`10723:7233` gRPC / `10823:8233` Web UI、命名卷 `temporal-data:/data` SQLite 持久化、`temporal operator cluster health` 健康检查、`512m` 内存上限）；`backend` 继续无 `env_file` 且隔离 `MYSQL_ROOT_PASSWORD`，显式映射 `TEMPORAL_ENABLED`（默认 `false`）、`TEMPORAL_ADDRESS: temporal:7233`、`TEMPORAL_NAMESPACE`、`TEMPORAL_TASK_QUEUE`。
  - 同步 `.gitignore`（三段白名单放行 `temporal/`）、`.env.example`、`AGENTS.md` 与 `README.md`。
  - **CLI 健康检查修正**：Temporal CLI `1.11.0` 中健康检查子命令为 `temporal operator cluster health`（空格分隔，非 `cluster-health`），已实测输出 `SERVING` 且退出码 `0`。
- **环境变量变更**：
  - 新增键（均为非密钥项）：`TEMPORAL_CLI_VERSION`、`TEMPORAL_BIND_ADDRESS`、`TEMPORAL_GRPC_PORT`、`TEMPORAL_UI_PORT`、`TEMPORAL_MEM_LIMIT`、`TEMPORAL_ENABLED`、`TEMPORAL_NAMESPACE`、`TEMPORAL_TASK_QUEUE`。
- **已有数据卷迁移前置步骤**：
  - 新增命名卷 `temporal-data`（无现有卷破坏性变更）；严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - `TEMPORAL_ENABLED=false` 时前台与 `/health` 零强依赖；回滚保留 `temporal-data` 及既有数据库/Redis 命名卷。

### [事件台账底座（第 7/8 表 wisp_events / wisp_event_items）与小纸条关联列动态迁移] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（尚未提交）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：当前未改动
  - MySQL 开发镜像：`wisp-mysql:8.4`（镜像 ID：`sha256:1d03e9dd88375708b6be746aad3fde1676b4157010246c93ac33c8f00cf5c8db`）
  - Redis 开发镜像：`wisp-redis:7-alpine`（镜像 ID：`sha256:f3a8f0e503d8cc1aa226855797c7a99ddb9550823ec58d4d6709dca4cfdc5ba4`）
  - Neo4j 开发镜像：`wisp-neo4j:5.26-community`（镜像 ID：`sha256:996e8cb7d028803804b62e4e3c75f27d67b725eed64ea34cc6bcc89050052728`）
- **变更内容**：
  - 新增 MySQL 8.4 动态幂等增量迁移脚本 `mysql/migrations/002-add-events-and-guidance-event-link.sql`：创建第 7/8 张业务表 `wisp_events`、`wisp_event_items`，并通过 `INFORMATION_SCHEMA` + `PREPARE / EXECUTE / DEALLOCATE PREPARE` 为 `wisp_guidance_notes` 增量补充 `source_event_id`、`idempotency_key`、`idx_wisp_guidance_source_event` 与 `uk_wisp_guidance_idem`。
  - 同步 `mysql/init/002-wisp-schema.sql` 至 8 张业务表（13 张共库表基线），同步 `mysql/migrations/README.md` 与 `README.md`。
- **环境变量变更**：
  - 无新增、变更或废弃环境变量。
- **已有数据卷迁移前置步骤**：
  - 备份 MySQL 后显式执行 `mysql/migrations/002-add-events-and-guidance-event-link.sql`（可幂等重跑），确认 13 张表齐全且不执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 回滚时保留 `mysql-data`、`redis-data` 与 `neo4j-data` 命名卷不变，仅恢复代码或镜像标签；严禁直接 `DROP TABLE` 清空台账。

### [Redis 7 基础设施（10379）、第 6 张表 wisp_employee_pins 与可插拔认证] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前工作区变更（尚未提交）
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前工作区变更（尚未提交）
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`（本次零改动）
  - Redis 开发镜像：`wisp-redis:7-alpine`（镜像 ID：`sha256:f3a8f0e503d8cc1aa226855797c7a99ddb9550823ec58d4d6709dca4cfdc5ba4`）
  - MySQL 开发镜像：`wisp-mysql:8.4`（镜像 ID：`sha256:1d03e9dd88375708b6be746aad3fde1676b4157010246c93ac33c8f00cf5c8db`）
  - Neo4j 开发镜像：`wisp-neo4j:5.26-community`（镜像 ID：`sha256:996e8cb7d028803804b62e4e3c75f27d67b725eed64ea34cc6bcc89050052728`）
- **变更内容**：
  - 新增 `redis/` 基础设施目录（`Dockerfile`、`redis.conf` 开启 `appendonly yes` / `maxmemory 256mb` / `noeviction`、白名单 `.dockerignore`），并在 `.gitignore` 完成三段式放行。
  - `docker-compose.yaml` 新增 `redis` 服务（独立 `REDIS_BIND_ADDRESS`、宿主机默认 `127.0.0.1:10379:6379`、不挂 `env_file`、启动参数注入密码、`REDISCLI_AUTH` `$$` 健康检查、`redis-data` 命名卷），`backend` 增加 `depends_on: redis (service_healthy)` 并显式注入 `REDIS_*` 与认证/钉钉/飞书配置键（含默认留空的 `AUTH_TRUSTED_PROXY_CIDRS`，配合后端 `--no-proxy-headers` 统一由应用层白名单控制转发头解析；继续无 `env_file`，确保 `MYSQL_ROOT_PASSWORD` 绝不进入 `backend`）。
  - 同步 `mysql/init/002-wisp-schema.sql` 为 6 张业务表（11 表共库），并新增幂等增量迁移 `mysql/migrations/001-add-employee-pins.sql`。
  - 同步 `AGENTS.md`（补充 `redis` 禁止 `env_file`）、`README.md`、`.env.example` 与 `mysql/migrations/README.md`。
- **环境变量变更**：
  - 新增键：`REDIS_VERSION`、`REDIS_BIND_ADDRESS`、`REDIS_PORT`、`REDIS_DB`、`REDIS_PASSWORD`（密钥留空）、`REDIS_KEY_PREFIX`、`REDIS_CONNECT_TIMEOUT_SECONDS`、`REDIS_SOCKET_TIMEOUT_SECONDS`、`REDIS_MEM_LIMIT`、`AUTH_SESSION_TTL_SECONDS`、`AUTH_PROVIDERS`、`AUTH_PIN_MAX_ATTEMPTS`、`AUTH_PIN_LOCKOUT_SECONDS`、`AUTH_PIN_GLOBAL_MAX_ATTEMPTS`、`AUTH_TRUSTED_PROXY_CIDRS`、`DINGTALK_ENABLED`、`DINGTALK_CORP_ID`、`DINGTALK_APP_KEY`、`DINGTALK_APP_SECRET`（密钥留空）、`FEISHU_ENABLED`、`FEISHU_APP_ID`、`FEISHU_APP_SECRET`（密钥留空）。
- **已有数据卷迁移前置步骤**：
  - 备份 MySQL 后执行幂等脚本 `mysql/migrations/001-add-employee-pins.sql`；`redis-data` 为新增命名卷；升级前按 `.env.example` 增量补充 `REDIS_PASSWORD` 与认证键，严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 回滚时保留 `mysql-data` 与 `redis-data` 命名卷不变，仅恢复对应提交或镜像标签。

### [v0.1.0 首个公开基线发布与 backend 显式环境变量隔离] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：本次首提交
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：`f985bc6`
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：`0151bc9`
  - `agent-core` 依赖基线：`7bfb55c`；`presence-be` 依赖基线：`90e2e2a`
  - MySQL 开发镜像：`wisp-mysql:8.4`（镜像 ID：`sha256:1d03e9dd88375708b6be746aad3fde1676b4157010246c93ac33c8f00cf5c8db`）
  - Neo4j 开发镜像：`wisp-neo4j:5.26-community`（镜像 ID：`sha256:996e8cb7d028803804b62e4e3c75f27d67b725eed64ea34cc6bcc89050052728`）
- **变更内容**：
  - `docker-compose.yaml` 移除 `backend.env_file`，改为 `backend.environment` 显式映射后端消费的全部环境变量，彻底隔离 `MYSQL_ROOT_PASSWORD`（仅注入 `mysql` 容器）；固定 `HY_MEMORY_STORAGE_DIR=/workspace/data/hy_memory`；将 `BACKEND_MEM_LIMIT` 默认调至 `1g`；清理 `backend.healthcheck` 过时注释。
  - `.env.example` 与 `README.md` 同步全部 `T-012` 配置键、单 worker 约束、SSE/WS 代理与浏览器一次性票据说明。
  - 完成三仓 `project-release-prep` Public 级发布前校验并推送至个人 GitHub（`caicai-6666`）。
- **环境变量变更**：
  - 新增键：`APP_NAME`、`ACCESS_TOKEN_EXPIRE_MINUTES`、`MYSQL_CONNECT_TIMEOUT_SECONDS`、`MYSQL_OPERATION_TIMEOUT_SECONDS`、`WISP_MAX_HOPS`、`WISP_VOICE_PROACTIVE_ENABLED`、`WISP_VOICE_COOLDOWN_SECONDS`、`WISP_DEFAULT_ARTIFACT_SENSITIVITY`、`WISP_GUIDANCE_MAX_ACTIVE`、`WISP_APPROVER_AUTH_SUBJECTS`、`WISP_ARTIFACT_MAX_UPLOAD_BYTES`、`WISP_ARTIFACT_INSPECT_MAX_CHARS`、`HY_MEMORY_LLM_BASE_URL`、`HY_MEMORY_LLM_API_KEY`、`HY_MEMORY_LLM_MODEL`、`HY_MEMORY_EMBEDDING_BASE_URL`、`HY_MEMORY_EMBEDDING_API_KEY`、`HY_MEMORY_EMBEDDING_MODEL`、`HY_MEMORY_EMBEDDING_DIMS`、`LLM_BASE_URL`、`LLM_API_KEY`、`LLM_MODEL_NAME`、`LLM_PROFILE`、`LLM_TOKEN_COUNTER_MODE`、`LLM_TIMEOUT_SECONDS`、`LLM_CONTEXT_WINDOW_TOKENS`、`VOICE_ENABLED`、`VOICE_ASR_PROVIDER`、`VOICE_TTS_PROVIDER`、`VOICE_VAD_PROVIDER`、`VOICE_ASR_API_KEY`、`VOICE_TTS_API_KEY`、`VOICE_ASR_MODEL`、`VOICE_TTS_MODEL`、`VOICE_VAD_MODEL_PATH`、`VOICE_MAX_CONCURRENT_SESSIONS`、`VOICE_WS_TICKET_TTL_SECONDS`（所有密钥与 API Key 严格留空）。
  - 变更默认值：`BACKEND_MEM_LIMIT=1g`。
- **已有数据卷迁移前置步骤**：
  - 无需额外迁移脚本；升级时按 `.env.example` 增量补充上述键名并保持已有 `.env` 密钥不变，严禁执行 `docker compose down --volumes`。
- **回滚注意事项**：
  - 如需回退配置，仅恢复对应提交或镜像标签并保持命名卷不变。

### [MySQL 8.4 集成、10000 系端口与子路径对齐] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前尚未创建 Git 提交
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前尚未创建 Git 提交
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：当前尚未创建 Git 提交
  - `agent-core` 源码基线：`7bfb55c`（`001-agent-core-schema.sql` 逐字对齐 `src/agent_core/adapters/schema/mysql.sql`）
  - MySQL 开发镜像：`wisp-mysql:8.4`（镜像 ID：`sha256:1d03e9dd88375708b6be746aad3fde1676b4157010246c93ac33c8f00cf5c8db`，构建自 `mysql:8.4`）
  - Neo4j 开发镜像：`wisp-neo4j:5.26-community`（镜像 ID：`sha256:996e8cb7d028803804b62e4e3c75f27d67b725eed64ea34cc6bcc89050052728`，容器无损切端口至 `10474`/`10687`，保留原命名卷与密码）
  - 后端 / 前端容器镜像：当前尚未保留常驻镜像
- **变更内容**：
  - 新增 `mysql/` 基础设施目录：`Dockerfile`（固定 `mysql:8.4`）、`.dockerignore`、`wisp-mysql.cnf`（`utf8mb4`、`utf8mb4_0900_ai_ci`、`+00:00`）、`init/001-agent-core-schema.sql`（5 张框架表，保留 `utf8mb4_bin`）、`init/002-wisp-schema.sql`（5 张 `wisp_*` 业务表含 `wisp_guidance_notes`）、`migrations/README.md`。
  - `docker-compose.yaml` 新增 `mysql` 服务（独立 `MYSQL_BIND_ADDRESS`、不挂 `env_file`、`mysql-data` 命名卷、`$$` 转义健康检查），`backend` 增加 `depends_on: mysql (service_healthy)` 并显式固定 `APP_PATH_PREFIX=/artisan-engine/wisp/api`、`MYSQL_HOST=mysql`、`MYSQL_PORT=3306`。
  - 全部宿主机默认发布端口收拢至 `10000`–`11000` 区间：`BACKEND_PORT=10000`、`FRONTEND_PORT=10080`、`MYSQL_PORT=10306`、`NEO4J_HTTP_PORT=10474`、`NEO4J_BOLT_PORT=10687`（容器内监听端口仍为 `8000`/`80`/`3306`/`7474`/`7687`）。
  - 同步更新 `.gitignore`（三段式放行 `mysql/`）、`.env.example` 与 `README.md`。
- **环境变量变更**：
  - 新增键：`MYSQL_VERSION`、`MYSQL_BIND_ADDRESS`、`MYSQL_PORT`、`MYSQL_DATABASE`、`MYSQL_USER`、`MYSQL_PASSWORD`（严格留空）、`MYSQL_ROOT_PASSWORD`（严格留空）、`MYSQL_MEM_LIMIT`。
  - 更新默认值：`BACKEND_PORT=10000`、`FRONTEND_PORT=10080`、`NEO4J_HTTP_PORT=10474`、`NEO4J_BOLT_PORT=10687`、`APP_PATH_PREFIX=/artisan-engine/wisp/api`。
  - 移除注释占位：`DATABASE_URL`。
- **已有数据卷迁移前置步骤**：
  - `mysql/init/` 仅在 `mysql-data` 首次为空初始化时自动执行，后续变更须通过 `mysql/migrations/` 管理。
  - 既有本机 `wisp-neo4j-dev` 仅删除重建容器切换宿主机端口，严禁删除 `wisp-neo4j-dev-data` / `wisp-neo4j-dev-logs` 命名卷。
- **回滚注意事项**：
  - 严禁执行 `docker compose down --volumes`。

### [Neo4j 基础设施集成] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库（`wisp-deploy`）：当前尚未创建 Git 提交
  - 后端源码（`BACKEND_SOURCE` / `wisp-be`）：当前尚未创建 Git 提交
  - 前端源码（`FRONTEND_SOURCE` / `wisp-fe`）：当前尚未创建 Git 提交
  - Neo4j 开发镜像：`wisp-neo4j:5.26-community`（镜像 ID：`sha256:996e8cb7d028803804b62e4e3c75f27d67b725eed64ea34cc6bcc89050052728`，构建自 `neo4j:5.26-community`，离线预装 APOC Core）
  - 后端 / 前端容器镜像：当前尚未构建
- **变更内容**：
  - 新增 `neo4j/` 基础设施目录：`Dockerfile`（离线复制 `/var/lib/neo4j/labs/apoc-*-core.jar` 至 `/var/lib/neo4j/plugins/` 并内置 `init/`）、`.dockerignore`、`init/001-baseline-schema.cypher`（13 项幂等基线约束/索引，与 `wisp-be` 存储契约逐字对齐）、`migrations/README.md`。
  - 在 `docker-compose.yaml` 新增 `neo4j` 服务（独立 `NEO4J_BIND_ADDRESS`、不挂载 `env_file`、不覆盖 `/plugins`、`neo4j-data` 与 `neo4j-logs` 命名卷、`$$` 转义健康检查），并为 `backend` 添加 `depends_on: neo4j (service_healthy)` 与 `NEO4J_URI: bolt://neo4j:7687` 拓扑覆盖。
  - 同步更新 `.gitignore`（三段式放行 `neo4j/`）、`.env.example` 与 `README.md`。
- **环境变量变更**：
  - 新增键：`NEO4J_VERSION`、`NEO4J_BIND_ADDRESS`、`NEO4J_HTTP_PORT`、`NEO4J_BOLT_PORT`、`NEO4J_USER`、`NEO4J_PASSWORD`（严格留空）、`NEO4J_DATABASE`、`NEO4J_HEAP_INITIAL_SIZE`、`NEO4J_HEAP_MAX_SIZE`、`NEO4J_PAGECACHE_SIZE`、`NEO4J_MEM_LIMIT`。
- **已有数据卷迁移前置步骤**：
  - 首次空卷 `healthy` 启动后须显式执行 `/opt/wisp-neo4j/init/001-baseline-schema.cypher`；`NEO4J_AUTH` 仅在空卷首次初始化生效。
- **回滚注意事项**：
  - 严禁执行 `docker compose down --volumes`；后续增量迁移（如向量索引）须通过 `neo4j/migrations/` 管理。

### [初始化基线] - 2026-12-27

- **关联版本与提交号**：
  - deploy 仓库：`<待补充初始提交号>`
  - 后端源码（`BACKEND_SOURCE`）：`<待补充提交号>`
  - 前端源码（`FRONTEND_SOURCE`）：`<待补充提交号>`
  - 容器镜像 ID：`<首次构建后记录>`
- **变更内容**：
  - 完成 `wisp-deploy` 独立部署仓库初始化，启用 `docker-compose.yaml` 单入口编排、白名单 `.gitignore` 与密钥留空 `.env.example`。
- **环境变量变更**：
  - 初始基线键集见 `.env.example`。
- **已有数据卷迁移前置步骤**：
  - 无（首次初始化）。
- **回滚注意事项**：
  - 严禁在回滚过程中使用 `docker compose down --volumes` 清空持久化命名卷。
