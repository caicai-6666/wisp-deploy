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
