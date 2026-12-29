# 灵犀（Wisp） · 部署

本仓库为 `灵犀（Wisp）`（`wisp`）的独立部署配置仓库，仅负责容器编排、环境模板与部署运行维护，不存放前后端业务源码与运行数据。

> 仓库协作边界与安全红线见 [`AGENTS.md`](AGENTS.md)，历次版本升级与迁移记录见 [`CHANGELOG.md`](CHANGELOG.md)。

---

## 阅读入口

- [1. 部署范围与版本](#1-部署范围与版本)
- [2. 目录与源码](#2-目录与源码)
- [3. 首次启动](#3-首次启动)
- [4. 访问地址与网络](#4-访问地址与网络)
- [5. 数据卷与初始化边界](#5-数据卷与初始化边界)
- [6. 配置原则与外部依赖](#6-配置原则与外部依赖)
- [7. 升级与回滚](#7-升级与回滚)
- [8. 排查清单](#8-排查清单)
- [9. 提交边界与验证记录](#9-提交边界与验证记录)

---

## 1. 部署范围与版本

| 服务名 | 本仓库负责内容 | 源码或外部依赖说明 |
| --- | --- | --- |
| `mysql` | `mysql:8.4` 镜像构建（字符集 `utf8mb4` / UTC 时区）、空卷初始化 16 张表（5 框架表 + 11 业务表，含 `wisp_employee_pins`、`wisp_events`、`wisp_event_items`、`wisp_event_edges`、`wisp_external_references`、`wisp_chat_turn_citations`、Guidance Box 版 `wisp_guidance_notes`、20 列文件系统轻索引版 `wisp_work_notes` 与新增 10 个标准 PDF 渲染件元数据列的 `wisp_artifacts`）、`mysql-data` 命名卷、健康检查与独立回环端口绑定 | 基础设施配置位于 `mysql/`；增量迁移规范见 [`mysql/migrations/README.md`](mysql/migrations/README.md)（`009-work-notes-filesystem.sql` 与 `010-artifact-rendered-pdf.sql` 均暂未在实机业务库 `wisp` 自动执行） |
| `neo4j` | `neo4j:5.26-community` 镜像构建（离线预装 APOC Core）、基线 Schema 只读内置、`neo4j-data`/`neo4j-logs` 命名卷、健康检查与独立回环端口绑定 | 基础设施配置位于 `neo4j/`；增量迁移规范见 [`neo4j/migrations/README.md`](neo4j/migrations/README.md) |
| `redis` | `redis:7-alpine` 镜像构建（`appendonly yes`、`maxmemory 256mb`、`noeviction`）、密码认证、`redis-data` 命名卷、健康检查与独立回环端口绑定（`10379`） | 基础设施配置位于 `redis/`；承载 7 天滑动会话、PIN 防爆破限流与语音 WS 原子 `GETDEL` 一次性票据 |
| `temporal` | `temporalio/temporal:1.11.0`（锁定版本，禁 `latest`）单容器 SQLite 持久化、`temporal-data` 命名卷、健康检查与独立回环端口绑定（`10723` gRPC / `10823` Web UI） | 基础设施配置位于 `temporal/`；承载后台长任务持久化工作流，默认 `TEMPORAL_ENABLED=false` 不阻断前台启动 |
| `backend` | 镜像构建触发、显式 `environment` 注入（不含 `MYSQL_ROOT_PASSWORD`，固定 `DATA_DIR=/workspace/data`、`HY_MEMORY_STORAGE_DIR=/workspace/data/hy_memory`、`MYSQL_HOST=mysql`、`NEO4J_URI=bolt://neo4j:7687`、`REDIS_HOST=redis`、`TEMPORAL_ADDRESS=temporal:7233`、`APP_PATH_PREFIX=/artisan-engine/wisp/api`）、`WISP_WORK_NOTE_*` 3 项、`RELAY_MINER_*` 9 项与匠擎工坊 Forge / 自动转换 10 项（`WISP_MCP_CONCH_*` 7 项 + `WISP_ARTIFACT_*` 3 项）非密钥参数显式映射、`backend-data` 命名卷挂载（承载 `artifacts/` 原件、惰性 `artifacts_rendered/` 渲染 PDF、`hy_memory/` 与 `work_notes/<employee_id>/`）、依赖 `mysql`、`neo4j` 与 `redis` 健康、健康检查（根 `/health` 与 API `/health` 已落地）、默认 `1g` 内存上限与端口映射 | 源码位于 `BACKEND_SOURCE`（自身维护 `Dockerfile`、`.dockerignore`、`--workers 1` 与健康检查端点） |
| `frontend` | Nginx 静态构建与反代编排（子路径 `/artisan-engine/wisp/`）、`BACKEND_UPSTREAM` 注入、健康检查与端口映射 | 源码位于 `FRONTEND_SOURCE`（自身维护 `Dockerfile`、`.dockerignore` 与 `nginx.conf`） |

- **版本与升级记录**：逐次版本变更、三方提交号对齐、新增配置项与数据卷迁移步骤统一记录在 [`CHANGELOG.md`](CHANGELOG.md)。

---

## 2. 目录与源码

```text
wisp-deploy/
├── AGENTS.md                 # 部署协作规范与安全红线
├── README.md                 # 常驻部署操作手册（本文件）
├── CHANGELOG.md              # 独立版本升级、提交号与迁移记录
├── .env.example              # 环境变量模板（密钥严格留空）
├── .gitignore                # 白名单忽略规则（忽略 .env、嵌套源码与 backup/）
├── docker-compose.yaml       # 统一生产主编排文件（单一入口）
├── mysql/                    # MySQL 8.4 LTS 基础设施配置（16 表空卷基线）
│   ├── Dockerfile            # 基于 mysql:8.4 注入配置与空卷初始化 SQL
│   ├── .dockerignore         # 白名单构建上下文
│   ├── wisp-mysql.cnf        # utf8mb4 + utf8mb4_0900_ai_ci + UTC 时区
│   ├── init/
│   │   ├── 001-agent-core-schema.sql # 逐字对齐 agent-core 5 张框架表
│   │   └── 002-wisp-schema.sql       # wisp-be 11 张业务表基线 DDL
│   └── migrations/
│       ├── 001-add-employee-pins.sql                 # 已有库幂等新增 wisp_employee_pins 迁移
│       ├── 002-add-events-and-guidance-event-link.sql # 已有库幂等新增 wisp_events/wisp_event_items 与小纸条关联列迁移
│       ├── 003-add-event-edges.sql                   # 已有库幂等新增 wisp_event_edges 显式因果 DAG 边表迁移
│       ├── 004-artifact-visibility-and-relay-artifacts.sql # 原件透明度 visibility 与协同 cited_artifact_ids_json 迁移
│       ├── 005-citations-and-public-notes.sql        # 公开笔记索引与双引用轻量指针表迁移（16 表）
│       ├── 006-employee-avatars.sql                  # 历史迁移（已由 008 移除对应 3 列，保留序列连续）
│       ├── 007-guidance-box.sql                      # wisp_guidance_notes 5 状态机与任务箱列迁移
│       ├── 008-drop-employee-avatars.sql             # 取消用户头像功能，幂等移除 wisp_employees 头像 3 列
│       ├── 009-work-notes-filesystem.sql             # wisp_work_notes 升级为 20 列文件系统轻索引表并移除 content 列（暂未在实机业务库 wisp 自动执行）
│       ├── 010-artifact-rendered-pdf.sql             # wisp_artifacts 新增 10 个标准 PDF 渲染件元数据列（暂未在实机业务库 wisp 自动执行）
│       └── README.md                                 # 已有数据卷增量迁移规范
├── neo4j/                    # Neo4j 5.26 Community 基础设施配置（离线 APOC Core）
│   ├── Dockerfile            # 复制内置 apoc-*-core.jar 并内置基线 Schema
│   ├── .dockerignore         # 白名单构建上下文
│   ├── init/
│   │   └── 001-baseline-schema.cypher # 13 项幂等基线约束/索引（首次启动后显式执行）
│   └── migrations/
│       └── README.md         # 已有数据卷增量迁移规范
├── redis/                    # Redis 7 基础设施配置（会话、限流与 WS 票据）
│   ├── Dockerfile            # 基于 redis:7-alpine 注入基线配置
│   ├── .dockerignore         # 白名单构建上下文
│   └── redis.conf            # appendonly yes、maxmemory 256mb、noeviction
└── temporal/                 # Temporal 持久化工作流基础设施（锁定 1.11.0，SQLite 命名卷）
    ├── Dockerfile            # 锁定 temporalio/temporal:1.11.0 并授权 /data
    └── .dockerignore         # 首行 ** 白名单仅放行 Dockerfile
```

### 源码放置与开发期约定

1. **部署期默认嵌套布局**：`.env.example` 与 `docker-compose.yaml` 默认按部署期将源码克隆在 deploy 目录内部编写（`BACKEND_SOURCE=./wisp-be`、`FRONTEND_SOURCE=./wisp-fe`），并由 `.gitignore` 屏蔽嵌套源码目录。
2. **开发期平级切换**：若在本地将源码仓库与 deploy 仓库平级放置，仅需在本机 `.env` 中覆盖 `BACKEND_SOURCE=../wisp-be` 与 `FRONTEND_SOURCE=../wisp-fe`，切勿修改 `.env.example` 的部署期默认结构。
3. **开发期不使用 deploy**：本仓库不提供 `docker-compose.dev.yaml`。本地开发直接在 IDE 中启动后端服务并保持与本仓库 `.env.example` 配置键名同步。

---

## 3. 首次启动

> **前置条件**：已安装 Docker 与 Docker Compose 插件；`BACKEND_SOURCE` 与 `FRONTEND_SOURCE` 指向的源码目录已就位且各自包含 `Dockerfile`、`.dockerignore` 与健康检查配置。

1. **安全创建 `.env`（严禁覆盖已有 `.env`）**：
   ```bash
   test -f .env || cp .env.example .env
   chmod 600 .env
   ```
2. **填写 `.env` 中的必填密钥与实际参数**（如 `AUTH_SECRET_KEY`、`MYSQL_ROOT_PASSWORD`、`MYSQL_PASSWORD`、`NEO4J_PASSWORD`、`REDIS_PASSWORD` 及外部依赖地址；含 `$`、`#`、空格或 JSON 的值用单引号包裹；`NEO4J_PASSWORD` 避免包含 `/` 以兼容 `NEO4J_AUTH` 语法）。
3. **静态校验 Compose 配置（严禁输出展开密钥）**：
   ```bash
   docker compose config --quiet
   ```
4. **构建并启动服务，等待全部服务进入 `healthy` 状态**：
   ```bash
   docker compose up -d --build --wait
   ```
5. **首次 `healthy` 启动后显式导入 Neo4j 基线 Schema**（MySQL 空卷初始化脚本已自动执行建齐 16 张表；Neo4j 官方镜像不会自动执行 `.cypher`，脚本全部带 `IF NOT EXISTS` 可幂等重跑）：
   ```bash
   docker compose exec -T neo4j sh -c 'cypher-shell -a bolt://127.0.0.1:7687 -u "${NEO4J_AUTH%%/*}" -p "${NEO4J_AUTH#*/}" -f /opt/wisp-neo4j/init/001-baseline-schema.cypher'
   ```
6. **核对容器状态与本地探针响应**（后端默认根路径 `/health`，前端根路径 `/healthz`；**注意**：当前 Shell 不会自动读取 `.env`，若 `.env` 覆盖了非默认宿主机端口，请在命令中显式替换或传入 `NEO4J_HTTP_PORT`、`TEMPORAL_UI_PORT`、`BACKEND_PORT`、`FRONTEND_PORT`）：
   ```bash
   docker compose ps
   docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysqladmin ping -h 127.0.0.1 -u "$MYSQL_USER" --silent'
   docker compose exec -T redis sh -c 'REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli -h 127.0.0.1 -p 6379 ping'
   curl -fsS -o /dev/null -w '%{http_code}\n' "http://127.0.0.1:${NEO4J_HTTP_PORT:-10474}"
   curl -fsS -o /dev/null -w '%{http_code}\n' "http://127.0.0.1:${TEMPORAL_UI_PORT:-10823}"
   curl -fsS "http://127.0.0.1:${BACKEND_PORT:-10000}/health"
   curl -fsS "http://127.0.0.1:${FRONTEND_PORT:-10080}/healthz"
   ```

---

## 4. 访问地址与网络

| 服务 | 宿主机监听地址（默认仅回环，10000–11000） | 容器内网地址 | 说明 |
| --- | --- | --- | --- |
| `mysql` | `mysql://${MYSQL_BIND_ADDRESS:-127.0.0.1}:${MYSQL_PORT:-10306}` | `mysql:3306` | 使用独立 `MYSQL_BIND_ADDRESS`（默认仅回环 `127.0.0.1`，不与前后端共用 `BIND_ADDRESS`） |
| `neo4j` | `http://${NEO4J_BIND_ADDRESS:-127.0.0.1}:${NEO4J_HTTP_PORT:-10474}`<br>`bolt://${NEO4J_BIND_ADDRESS:-127.0.0.1}:${NEO4J_BOLT_PORT:-10687}` | `bolt://neo4j:7687` | 使用独立 `NEO4J_BIND_ADDRESS`（默认仅回环 `127.0.0.1`，不与前后端共用 `BIND_ADDRESS`） |
| `redis` | `redis://${REDIS_BIND_ADDRESS:-127.0.0.1}:${REDIS_PORT:-10379}` | `redis://redis:6379` | 使用独立 `REDIS_BIND_ADDRESS`（默认仅回环 `127.0.0.1`，不与前后端共用 `BIND_ADDRESS`） |
| `temporal` | `${TEMPORAL_BIND_ADDRESS:-127.0.0.1}:${TEMPORAL_GRPC_PORT:-10723}`（gRPC）<br>`http://${TEMPORAL_BIND_ADDRESS:-127.0.0.1}:${TEMPORAL_UI_PORT:-10823}`（UI） | `temporal:7233` | 使用独立 `TEMPORAL_BIND_ADDRESS`（默认仅回环 `127.0.0.1`，不与前后端共用 `BIND_ADDRESS`） |
| `backend` | `http://${BIND_ADDRESS:-127.0.0.1}:${BACKEND_PORT:-10000}/artisan-engine/wisp/api/` | `http://backend:8000` | 业务 API 统一前缀 `/artisan-engine/wisp/api`（无 `/dev`）；根 `/health` 供探针使用 |
| `frontend` | `http://${BIND_ADDRESS:-127.0.0.1}:${FRONTEND_PORT:-10080}/artisan-engine/wisp/` | `http://frontend:80` | 托管子路径 `/artisan-engine/wisp/` 并反代 `/artisan-engine/wisp/api/` 至 `backend:8000` |

- **绑定地址安全**：`BIND_ADDRESS`、`MYSQL_BIND_ADDRESS`、`NEO4J_BIND_ADDRESS`、`REDIS_BIND_ADDRESS` 与 `TEMPORAL_BIND_ADDRESS` 默认均为 `127.0.0.1`，仅限本机或前置反向代理访问；严禁未经访问控制直接设为 `0.0.0.0`。放开前后端网关绑定时，数据库、Redis 与 Temporal 绑定地址必须继续保持回环或受控内网。
- **流式接口与反向代理**：`wisp-be` 当前固定单 worker（`--workers 1`）以兼容共享 `HyMemoryEngine` 与常驻 `AgentRuntime`（统一 7 天滑动会话、PIN 限流与浏览器语音 WS 一次性票据均已迁至 Redis，采用原子 `GETDEL` 消费即焚）；若外层存在网关或反代，须对 SSE 流关闭响应缓冲与压缩（`proxy_buffering off`、`gzip off`），并正确传递 `Upgrade` / `Connection` 与子协议头（`Sec-WebSocket-Protocol: wisp.v1`，浏览器客户端先调 `POST /artisan-engine/wisp/api/voice/ticket` 获取一次性票据，严禁在 URL query 传长期凭据）。
- **PIN 登录反代来源 IP 限流说明**：后端容器与本地入口均已显式关闭 Uvicorn 默认 `proxy_headers`（`--no-proxy-headers` / `proxy_headers=False`），统一收口至单一白名单 `AUTH_TRUSTED_PROXY_CIDRS`（默认空，已在 `docker-compose.yaml` 的 `backend.environment` 显式映射）。未配置时**不信任任何转发头**，经 Compose `frontend`（Nginx）反代到达的登录请求将按反代对端 IP 共享同一限流桶（防止伪造 `X-Forwarded-For` / `X-Real-IP` 绕过限流）；如需按终端真实 IP 独立区分限流，须在受控内网核实反代源网段后在 `.env` 填入 `AUTH_TRUSTED_PROXY_CIDRS` 并确保外层反代覆盖重写可信转发头。

---

## 5. 数据卷与初始化边界

| 命名卷名 | 挂载服务 | 容器内路径 | 用途说明 |
| --- | --- | --- | --- |
| `mysql-data` | `mysql` | `/var/lib/mysql` | MySQL 8.4 持久化数据目录（16 张基线表） |
| `neo4j-data` | `neo4j` | `/data` | Neo4j 核心本体图数据库持久化存储 |
| `neo4j-logs` | `neo4j` | `/logs` | Neo4j 运行日志（严禁挂载卷覆盖 `/plugins` 以免遮蔽 APOC JAR） |
| `redis-data` | `redis` | `/data` | Redis 7 AOF 持久化数据目录（会话、限流与 WS 票据） |
| `temporal-data` | `temporal` | `/data` | Temporal 单容器 SQLite 持久化数据目录（`/data/temporal.db`） |
| `backend-data` | `backend` | `/workspace/data` | 后端应用运行时持久化数据目录（含 `artifacts/` 原始原件、惰性 `artifacts_rendered/` 转换标准 PDF、`hy_memory/` 长期记忆与 `work_notes/<employee_id>/` 个人 Markdown 工作笔记） |

- **持久化与卷隔离原则**：业务持久化数据统一使用顶层声明的命名卷，不使用宿主机业务目录 bind 挂载；变更 `.env` 中的 `COMPOSE_PROJECT_NAME` 会切换全新的命名卷命名空间，不会删除或迁移旧卷。
- **空卷初始化边界与增量迁移**：`mysql/init/` 下的 `001-agent-core-schema.sql` 与 `002-wisp-schema.sql` 仅在 `mysql-data` **首次为空初始化**时自动执行，已有卷变更须沉淀至 [`mysql/migrations/README.md`](mysql/migrations/README.md)；`NEO4J_AUTH` 仅在 `neo4j-data` 命名卷**首次为空初始化**时生效，后续修改 `.env` 中的 `NEO4J_PASSWORD` 不会自动改写已有图库密码（需在图库内显式改密）；`neo4j/init/001-baseline-schema.cypher` 需在首次 `healthy` 启动后显式执行，已有数据卷的增量变更（如向量索引）必须沉淀至 [`neo4j/migrations/README.md`](neo4j/migrations/README.md) 并在 [`CHANGELOG.md`](CHANGELOG.md) 记录前置步骤。
- **数据安全红线**：**严禁执行 `docker compose down --volumes`**（除非已确认备份并明确需要清空全部持久卷）。

---

## 6. 配置原则与外部依赖

1. **环境变量显式映射与 Root 凭据隔离**：`backend`、`mysql`、`neo4j`、`redis` 与 `temporal` **均严禁声明 `env_file: .env`**。`backend` 通过 `docker-compose.yaml` 的 `environment:` 段显式列举实际消费的全部业务变量（确保 `MYSQL_ROOT_PASSWORD` 仅注入 `mysql` 容器用于初始化，**绝不进入 `backend` 容器**），同时固定 `APP_ENV=production`、`APP_HOST=0.0.0.0`、`APP_PORT=8000`、`APP_PATH_PREFIX=/artisan-engine/wisp/api`、`DATA_DIR=/workspace/data`、`HY_MEMORY_STORAGE_DIR=/workspace/data/hy_memory`、`MYSQL_HOST=mysql`、`MYSQL_PORT=3306`、`NEO4J_URI=bolt://neo4j:7687`、`REDIS_HOST=redis`、`REDIS_PORT=6379`、`TEMPORAL_ADDRESS=temporal:7233` 等容器内拓扑变量，避免本地开发的 `127.0.0.1` 或相对路径污染容器。
2. **MySQL 与 Neo4j 合法配置键约束**：`mysql` 与 `neo4j` 仅传入各自合法配置键（Neo4j 防止触发 `Unrecognized setting`）；APOC Core 由 `neo4j/Dockerfile` 在构建阶段离线从 `/var/lib/neo4j/labs/` 复制至 `/var/lib/neo4j/plugins/`，不使用 `NEO4J_PLUGINS` 在启动期联网下载。
3. **特殊字符单引号规范**：`.env` 中若包含 `$`、`#`、空格或 JSON 字符串，必须使用单引号 `'...'` 包裹，防止 Compose 误插值或提前截断。
4. **修改 `.env` 生效方式**：修改 `.env` 后必须执行 `docker compose up -d --force-recreate`（或 `docker compose up -d --no-deps --force-recreate <service>`），仅执行 `restart` 不会重读 `.env`。
5. **访问宿主机外部服务**：`backend` 已配置 `extra_hosts: ["host.docker.internal:host-gateway"]`。当接入宿主机上运行的外部服务时，在 `.env` 中使用 `host.docker.internal:<端口>`，并确保宿主机服务监听容器网桥可达地址且防火墙放行。
6. **Entrance 统一通行证与默认 1M/16K 配置**：严禁将 `aep_` 令牌或公司私有域名写入 `.env`、`.env.example` 或仓库；若启用 `ENTRANCE_PASS_FILE`（或 `LLM_`/`HY_MEMORY_`/`VOICE_ENTRANCE_PASS_FILE`），请通过 `docker-compose.yaml` 注释示例以只读 `0600` 文件（属主 UID `10001`）挂载至容器内并在 `.env` 设置容器内路径（优先级：模块覆盖键 → `ENTRANCE_PASS_FILE` → 显式 URL/API Key，互斥即启动早失败）。主对话默认 `LLM_CONTEXT_WINDOW_TOKENS=1000000`、`LLM_MAX_COMPLETION_TOKENS=16000`（`entrance` 强校验 `<= 16000`；Entrance/通行证模式下严格白名单仅放行 `deepseek-flash`，拒绝 `deepseek-v4-pro` 及其他任意模型，锁定 `entrance` 协议防绕过，保留未配置待命与非 Entrance 直连兼容），`hy-memory` 默认 `HY_MEMORY_LLM_PROTOCOL=vllm`、`HY_MEMORY_LLM_ENABLE_THINKING=true`、`HY_MEMORY_EMBEDDING_SEND_DIMENSIONS=false`。
7. **匠擎工坊 Forge / MCP 网关（`artisan_conch` & 静默 `report_user_need`）与原件自动转换显式映射**：`backend.environment` 显式映射 **10 个非密钥键**（7 项 `WISP_MCP_CONCH_*` + 3 项 `WISP_ARTIFACT_*`），默认 `WISP_MCP_CONCH_ENABLED=false`（不创建客户端、零网络开销且不阻断 `/health`）、`WISP_MCP_CONCH_BASE_URL=http://host.docker.internal:11100/artisan-engine/forge`（对齐 Forge 前缀，依赖 `extra_hosts` 访问宿主机网关）、`WISP_MCP_CONCH_FILES_BASE_URL` 留空自动推导 `{base_url}/files`、`WISP_MCP_CONCH_ALLOW_SENSITIVE_ARTIFACTS=false` 默认阻断敏感原件外发；新增 3 项上传原件自动转标准 PDF 策略键：`WISP_ARTIFACT_AUTO_CONVERT_ENABLED=false`（开启为 `true` 时必须同时启用 `WISP_MCP_CONCH_ENABLED=true`）、`WISP_ARTIFACT_CONVERT_SYNC_WAIT_SECONDS=15`（短同步等待窗，超时转进程内受控后台续接）、`WISP_ARTIFACT_CONVERT_ALLOW_SENSITIVE=false`（默认阻断敏感原件自动外发转换）。转换后的标准渲染 PDF 惰性落盘于命名卷 `backend-data` 下的 `/workspace/data/artifacts_rendered/<employee_id>/<artifact_id>.pdf`（原始文件恒存 `/workspace/data/artifacts/`，`GET /artifacts/{id}/download` 与 `show_artifact` 100% 恒发原件，删除原件同步级联清理双轨文件）。后端 `pyproject.toml` 已锁定 `agent-core[mysql,hy-memory,pdf]@bf7b6e25b5a077588337bac92123ad2eae344a75`（补齐 `pymupdf`/`Pillow`）并将 `httpx>=0.27,<1` 设为正式运行时依赖，容器无需安装 dev 依赖即可启用。增量迁移 `mysql/migrations/010-artifact-rendered-pdf.sql` **本次无新镜像构建，且暂未在实机业务库 `wisp` 自动执行**；升级已有数据卷须停写、备份并按序在 `009` 之后显式执行 `010`（严禁执行 `docker compose down --volumes`，详见 [`CHANGELOG.md`](CHANGELOG.md)）。
8. **个人 Markdown 工作笔记文件系统策略与迁移状态**：`backend.environment` 显式透传 3 个非密钥 `WISP_WORK_NOTE_*` 策略键（`WISP_WORK_NOTE_MAX_BYTES=524288`、`WISP_WORK_NOTE_READ_MAX_LINES=200`、`WISP_WORK_NOTE_MAX_FILES_PER_EMPLOYEE=500`；`WISP_*` 策略项共 15 项）；正文落盘于命名卷 `backend-data` 下的 `/workspace/data/work_notes/<employee_id>/`。增量迁移脚本 `mysql/migrations/009-work-notes-filesystem.sql` **本次无新镜像构建，且暂未在实机业务库 `wisp` 自动执行**；升级已有数据卷前须先停写、双备份（MySQL + `backend-data`），先在 `content` 移除前导出并校验存量正文落盘至 `/workspace/data/work_notes/<employee_id>/legacy/<note_id>.md`，再按 [`CHANGELOG.md`](CHANGELOG.md) 显式执行 `009`（严禁先执行 `009` 再导出正文；严禁执行 `docker compose down --volumes`）。

---

## 7. 升级与回滚

1. **记录三方基准版本**：升级前在 [`CHANGELOG.md`](CHANGELOG.md) 记录升级前的 deploy 提交号、后端源码提交号、前端源码提交号与当前运行镜像 ID（`docker compose images`），并对关键数据卷执行离线或导出备份。
2. **增量同步配置**：拉取最新代码后对比 `.env.example` 与现有 `.env`，仅人工补入新增配置键，**严禁覆盖既有 `.env`**。
3. **验证并按健康依赖顺序滚动重建**（每步均须携带 `--wait` 并用 `&&` 串联，任一步骤失败即停止，确保 `mysql`、`neo4j`、`redis` → `backend` → `frontend` 依次进入 `healthy` 后再启动下游）：
   ```bash
   docker compose config --quiet && \
   docker compose up -d --build --no-deps --force-recreate --wait mysql && \
   docker compose up -d --build --no-deps --force-recreate --wait neo4j && \
   docker compose up -d --build --no-deps --force-recreate --wait redis && \
   docker compose up -d --build --no-deps --force-recreate --wait temporal && \
   docker compose up -d --build --no-deps --force-recreate --wait backend && \
   docker compose up -d --build --no-deps --force-recreate --wait frontend
   ```
4. **回滚原则**：回滚时切换源码与 deploy 至目标提交或使用已记录的旧镜像标签直接 `docker compose up -d --no-build --force-recreate`，禁止在事故现场无基线盲目重新构建覆盖旧镜像；若涉及数据卷变更，先核对 [`CHANGELOG.md`](CHANGELOG.md) 中的回滚与迁移说明。

---

## 8. 排查清单

### 常用只读诊断命令

```bash
docker compose ps
docker compose logs --tail=200 mysql
docker compose logs --tail=200 neo4j
docker compose logs --tail=200 redis
docker compose logs --tail=200 temporal
docker compose logs --tail=200 backend
docker compose logs --tail=200 frontend
docker compose ps --format json backend
docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysql -h 127.0.0.1 -u "$MYSQL_USER" -D "$MYSQL_DATABASE" -e "SHOW TABLES;"'
docker compose exec -T redis sh -c 'REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli -h 127.0.0.1 -p 6379 ping'
docker compose exec -T neo4j sh -c 'cypher-shell -a bolt://127.0.0.1:7687 -u "${NEO4J_AUTH%%/*}" -p "${NEO4J_AUTH#*/}" "RETURN apoc.version() AS apoc_version;"'
```

### 常见异常与优先检查项

| 异常表现 | 优先检查项 |
| --- | --- |
| `docker compose config --quiet` 报错退出 | 检查 `.env` 是否存在，以及 `${VAR:?请配置 .env}` 对应的 `AUTH_SECRET_KEY`、`MYSQL_ROOT_PASSWORD`、`MYSQL_PASSWORD`、`NEO4J_PASSWORD`、`REDIS_PASSWORD` 是否仍为空 |
| `mysql` 初始化失败或 `MySQLStorage.connect` 校验报排序规则错误 | 确认 `mysql/init/001-agent-core-schema.sql` 保留 `utf8mb4_bin` 且与 `agent-core` `schema/mysql.sql` 逐字一致，检查 `mysql/wisp-mysql.cnf` 是否生效 |
| `neo4j` 日志报 `Unrecognized setting` | 确认 `neo4j` 服务未误加 `env_file: .env`，且 `environment` 中仅含合法 Neo4j 配置键 |
| 修改 `NEO4J_PASSWORD` 后认证仍失败 | `NEO4J_AUTH` 仅在 `neo4j-data` 空卷首次初始化时生效；已有卷须进入图库显式修改密码（严禁误删卷） |
| 校验 APOC 时误用 `CALL apoc.version()` 报无此过程，或 `RETURN apoc.version()` 不可用 | APOC 5.26 中 `apoc.version()` 为**函数**而非过程，误用 `CALL` 报错属正常；请改用上方 `sh -c` + `RETURN apoc.version() AS apoc_version;` 验证（`sh -lc` 会重置 `PATH`）。仅当该函数确不可用时，再排查 `/var/lib/neo4j/plugins` 是否被卷覆盖、`apoc-*-core.jar` 是否存在及 `NEO4J_dbms_security_procedures_unrestricted`/`allowlist=apoc.*` |
| 修改 `.env` 后容器内配置未生效 | 确认是否仅运行了 `restart`；请改用 `docker compose up -d --force-recreate` |
| `backend` 健康检查持续 `unhealthy` | 核对容器内实际监听端口是否等于 `8000`、健康检查路径 `/health` 是否存在、探针是否绕过容器内代理 |
| 容器内无法连接宿主机外部服务 | 确认使用 `host.docker.internal` 而非 `127.0.0.1`，并检查宿主机监听网卡与防火墙规则 |
| `frontend` 返回 `502` 或接口代理异常 | 确认 `backend` 已 `healthy`，核对 `BACKEND_UPSTREAM` 与源码侧 `nginx.conf` 中 `NGINX_ENVSUBST_FILTER` 配置 |

---

## 9. 提交边界与验证记录

- **Git 提交边界**：仅提交 deploy 编排、环境示例模板（密钥留空）、白名单内基础设施配置与文档；`.env`、嵌套源码目录与 `backup/` 必须保持被 `.gitignore` 忽略。
- **校验安全**：向日志或外部渠道提供验证结果时，**严禁粘贴 `docker compose config` 的完整展开输出**，仅记录 `docker compose config --quiet` 退出状态、容器 `ps` 状态与脱敏后的接口验证结果。
- **链路验收提醒**：`healthcheck` 通过仅表示服务进程存活；生产上线后仍须独立验证真实业务接口、鉴权、持久卷读写及外部依赖链路。
