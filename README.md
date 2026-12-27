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
| `mysql` | `mysql:8.4` 镜像构建（字符集 `utf8mb4` / UTC 时区）、空卷初始化 10 张表（5 框架表 + 5 业务表）、`mysql-data` 命名卷、健康检查与独立回环端口绑定 | 基础设施配置位于 `mysql/`；增量迁移规范见 [`mysql/migrations/README.md`](mysql/migrations/README.md) |
| `neo4j` | `neo4j:5.26-community` 镜像构建（离线预装 APOC Core）、基线 Schema 只读内置、`neo4j-data`/`neo4j-logs` 命名卷、健康检查与独立回环端口绑定 | 基础设施配置位于 `neo4j/`；增量迁移规范见 [`neo4j/migrations/README.md`](neo4j/migrations/README.md) |
| `backend` | 镜像构建触发、显式 `environment` 注入（不含 `MYSQL_ROOT_PASSWORD`，固定 `DATA_DIR=/workspace/data`、`HY_MEMORY_STORAGE_DIR=/workspace/data/hy_memory`、`MYSQL_HOST=mysql`、`NEO4J_URI=bolt://neo4j:7687`、`APP_PATH_PREFIX=/artisan-engine/wisp/api`）、`backend-data` 命名卷挂载、依赖 `mysql` 与 `neo4j` 健康、健康检查（根 `/health` 与 API `/health` 已落地）、默认 `1g` 内存上限与端口映射 | 源码位于 `BACKEND_SOURCE`（自身维护 `Dockerfile`、`.dockerignore`、`--workers 1` 与健康检查端点） |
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
├── mysql/                    # MySQL 8.4 LTS 基础设施配置（10 表空卷基线）
│   ├── Dockerfile            # 基于 mysql:8.4 注入配置与空卷初始化 SQL
│   ├── .dockerignore         # 白名单构建上下文
│   ├── wisp-mysql.cnf        # utf8mb4 + utf8mb4_0900_ai_ci + UTC 时区
│   ├── init/
│   │   ├── 001-agent-core-schema.sql # 逐字对齐 agent-core 5 张框架表
│   │   └── 002-wisp-schema.sql       # wisp-be 首版 5 张业务表
│   └── migrations/
│       └── README.md         # 已有数据卷增量迁移规范
└── neo4j/                    # Neo4j 5.26 Community 基础设施配置（离线 APOC Core）
    ├── Dockerfile            # 复制内置 apoc-*-core.jar 并内置基线 Schema
    ├── .dockerignore         # 白名单构建上下文
    ├── init/
    │   └── 001-baseline-schema.cypher # 13 项幂等基线约束/索引（首次启动后显式执行）
    └── migrations/
        └── README.md         # 已有数据卷增量迁移规范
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
2. **填写 `.env` 中的必填密钥与实际参数**（如 `AUTH_SECRET_KEY`、`MYSQL_ROOT_PASSWORD`、`MYSQL_PASSWORD`、`NEO4J_PASSWORD` 及外部依赖地址；含 `$`、`#`、空格或 JSON 的值用单引号包裹；`NEO4J_PASSWORD` 避免包含 `/` 以兼容 `NEO4J_AUTH` 语法）。
3. **静态校验 Compose 配置（严禁输出展开密钥）**：
   ```bash
   docker compose config --quiet
   ```
4. **构建并启动服务，等待全部服务进入 `healthy` 状态**：
   ```bash
   docker compose up -d --build --wait
   ```
5. **首次 `healthy` 启动后显式导入 Neo4j 基线 Schema**（MySQL 空卷初始化脚本已自动执行建齐 10 张表；Neo4j 官方镜像不会自动执行 `.cypher`，脚本全部带 `IF NOT EXISTS` 可幂等重跑）：
   ```bash
   docker compose exec -T neo4j sh -c 'cypher-shell -a bolt://127.0.0.1:7687 -u "${NEO4J_AUTH%%/*}" -p "${NEO4J_AUTH#*/}" -f /opt/wisp-neo4j/init/001-baseline-schema.cypher'
   ```
6. **核对容器状态与本地探针响应**（后端默认根路径 `/health`，前端根路径 `/healthz`；**注意**：当前 Shell 不会自动读取 `.env`，若 `.env` 覆盖了非默认宿主机端口，请在命令中显式替换或传入 `MYSQL_PORT`、`NEO4J_HTTP_PORT`、`BACKEND_PORT`、`FRONTEND_PORT`）：
   ```bash
   docker compose ps
   docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysqladmin ping -h 127.0.0.1 -u "$MYSQL_USER" --silent'
   curl -fsS -o /dev/null -w '%{http_code}\n' "http://127.0.0.1:${NEO4J_HTTP_PORT:-10474}"
   curl -fsS "http://127.0.0.1:${BACKEND_PORT:-10000}/health"
   curl -fsS "http://127.0.0.1:${FRONTEND_PORT:-10080}/healthz"
   ```

---

## 4. 访问地址与网络

| 服务 | 宿主机监听地址（默认仅回环，10000–11000） | 容器内网地址 | 说明 |
| --- | --- | --- | --- |
| `mysql` | `mysql://${MYSQL_BIND_ADDRESS:-127.0.0.1}:${MYSQL_PORT:-10306}` | `mysql:3306` | 使用独立 `MYSQL_BIND_ADDRESS`（默认仅回环 `127.0.0.1`，不与前后端共用 `BIND_ADDRESS`） |
| `neo4j` | `http://${NEO4J_BIND_ADDRESS:-127.0.0.1}:${NEO4J_HTTP_PORT:-10474}`<br>`bolt://${NEO4J_BIND_ADDRESS:-127.0.0.1}:${NEO4J_BOLT_PORT:-10687}` | `bolt://neo4j:7687` | 使用独立 `NEO4J_BIND_ADDRESS`（默认仅回环 `127.0.0.1`，不与前后端共用 `BIND_ADDRESS`） |
| `backend` | `http://${BIND_ADDRESS:-127.0.0.1}:${BACKEND_PORT:-10000}/artisan-engine/wisp/api/` | `http://backend:8000` | 业务 API 统一前缀 `/artisan-engine/wisp/api`（无 `/dev`）；根 `/health` 供探针使用 |
| `frontend` | `http://${BIND_ADDRESS:-127.0.0.1}:${FRONTEND_PORT:-10080}/artisan-engine/wisp/` | `http://frontend:80` | 托管子路径 `/artisan-engine/wisp/` 并反代 `/artisan-engine/wisp/api/` 至 `backend:8000` |

- **绑定地址安全**：`BIND_ADDRESS`、`MYSQL_BIND_ADDRESS` 与 `NEO4J_BIND_ADDRESS` 默认均为 `127.0.0.1`，仅限本机或前置反向代理访问；严禁未经访问控制直接设为 `0.0.0.0`。放开前后端网关绑定时，`MYSQL_BIND_ADDRESS` 与 `NEO4J_BIND_ADDRESS` 必须继续保持回环或受控内网。
- **流式接口与反向代理**：`wisp-be` 当前固定单 worker（`--workers 1`）以兼容单进程内存态 `WebSocketTicketStore`、共享 `HyMemoryEngine` 与常驻 `AgentRuntime`；若外层存在网关或反代，须对 SSE 流关闭响应缓冲与压缩（`proxy_buffering off`、`gzip off`），并正确传递 `Upgrade` / `Connection` 与子协议头（`Sec-WebSocket-Protocol: wisp.v1`，浏览器客户端先调 `POST /artisan-engine/wisp/api/voice/ticket` 获取一次性票据，严禁在 URL query 传长期 JWT）。

---

## 5. 数据卷与初始化边界

| 命名卷名 | 挂载服务 | 容器内路径 | 用途说明 |
| --- | --- | --- | --- |
| `mysql-data` | `mysql` | `/var/lib/mysql` | MySQL 8.4 持久化数据目录（10 张基线表） |
| `neo4j-data` | `neo4j` | `/data` | Neo4j 核心本体图数据库持久化存储 |
| `neo4j-logs` | `neo4j` | `/logs` | Neo4j 运行日志（严禁挂载卷覆盖 `/plugins` 以免遮蔽 APOC JAR） |
| `backend-data` | `backend` | `/workspace/data` | 后端应用运行时持久化数据目录 |

- **持久化与卷隔离原则**：业务持久化数据统一使用顶层声明的命名卷，不使用宿主机业务目录 bind 挂载；变更 `.env` 中的 `COMPOSE_PROJECT_NAME` 会切换全新的命名卷命名空间，不会删除或迁移旧卷。
- **空卷初始化边界与增量迁移**：`mysql/init/` 下的 `001-agent-core-schema.sql` 与 `002-wisp-schema.sql` 仅在 `mysql-data` **首次为空初始化**时自动执行，已有卷变更须沉淀至 [`mysql/migrations/README.md`](mysql/migrations/README.md)；`NEO4J_AUTH` 仅在 `neo4j-data` 命名卷**首次为空初始化**时生效，后续修改 `.env` 中的 `NEO4J_PASSWORD` 不会自动改写已有图库密码（需在图库内显式改密）；`neo4j/init/001-baseline-schema.cypher` 需在首次 `healthy` 启动后显式执行，已有数据卷的增量变更（如向量索引）必须沉淀至 [`neo4j/migrations/README.md`](neo4j/migrations/README.md) 并在 [`CHANGELOG.md`](CHANGELOG.md) 记录前置步骤。
- **数据安全红线**：**严禁执行 `docker compose down --volumes`**（除非已确认备份并明确需要清空全部持久卷）。

---

## 6. 配置原则与外部依赖

1. **环境变量显式映射与 Root 凭据隔离**：`backend`、`mysql` 与 `neo4j` **均严禁声明 `env_file: .env`**。`backend` 通过 `docker-compose.yaml` 的 `environment:` 段显式列举实际消费的全部业务变量（确保 `MYSQL_ROOT_PASSWORD` 仅注入 `mysql` 容器用于初始化，**绝不进入 `backend` 容器**），同时固定 `APP_ENV=production`、`APP_HOST=0.0.0.0`、`APP_PORT=8000`、`APP_PATH_PREFIX=/artisan-engine/wisp/api`、`DATA_DIR=/workspace/data`、`HY_MEMORY_STORAGE_DIR=/workspace/data/hy_memory`、`MYSQL_HOST=mysql`、`MYSQL_PORT=3306`、`NEO4J_URI=bolt://neo4j:7687` 等容器内拓扑变量，避免本地开发的 `127.0.0.1` 或相对路径污染容器。
2. **MySQL 与 Neo4j 合法配置键约束**：`mysql` 与 `neo4j` 仅传入各自合法配置键（Neo4j 防止触发 `Unrecognized setting`）；APOC Core 由 `neo4j/Dockerfile` 在构建阶段离线从 `/var/lib/neo4j/labs/` 复制至 `/var/lib/neo4j/plugins/`，不使用 `NEO4J_PLUGINS` 在启动期联网下载。
3. **特殊字符单引号规范**：`.env` 中若包含 `$`、`#`、空格或 JSON 字符串，必须使用单引号 `'...'` 包裹，防止 Compose 误插值或提前截断。
4. **修改 `.env` 生效方式**：修改 `.env` 后必须执行 `docker compose up -d --force-recreate`（或 `docker compose up -d --no-deps --force-recreate <service>`），仅执行 `restart` 不会重读 `.env`。
5. **访问宿主机外部服务**：`backend` 已配置 `extra_hosts: ["host.docker.internal:host-gateway"]`。当接入宿主机上运行的外部服务时，在 `.env` 中使用 `host.docker.internal:<端口>`，并确保宿主机服务监听容器网桥可达地址且防火墙放行。

---

## 7. 升级与回滚

1. **记录三方基准版本**：升级前在 [`CHANGELOG.md`](CHANGELOG.md) 记录升级前的 deploy 提交号、后端源码提交号、前端源码提交号与当前运行镜像 ID（`docker compose images`），并对关键数据卷执行离线或导出备份。
2. **增量同步配置**：拉取最新代码后对比 `.env.example` 与现有 `.env`，仅人工补入新增配置键，**严禁覆盖既有 `.env`**。
3. **验证并按健康依赖顺序滚动重建**（每步均须携带 `--wait` 并用 `&&` 串联，任一步骤失败即停止，确保 `mysql`、`neo4j` → `backend` → `frontend` 依次进入 `healthy` 后再启动下游）：
   ```bash
   docker compose config --quiet && \
   docker compose up -d --build --no-deps --force-recreate --wait mysql && \
   docker compose up -d --build --no-deps --force-recreate --wait neo4j && \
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
docker compose logs --tail=200 backend
docker compose logs --tail=200 frontend
docker compose ps --format json backend
docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysql -h 127.0.0.1 -u "$MYSQL_USER" -D "$MYSQL_DATABASE" -e "SHOW TABLES;"'
docker compose exec -T neo4j sh -c 'cypher-shell -a bolt://127.0.0.1:7687 -u "${NEO4J_AUTH%%/*}" -p "${NEO4J_AUTH#*/}" "RETURN apoc.version() AS apoc_version;"'
```

### 常见异常与优先检查项

| 异常表现 | 优先检查项 |
| --- | --- |
| `docker compose config --quiet` 报错退出 | 检查 `.env` 是否存在，以及 `${VAR:?请配置 .env}` 对应的 `AUTH_SECRET_KEY`、`MYSQL_ROOT_PASSWORD`、`MYSQL_PASSWORD`、`NEO4J_PASSWORD` 是否仍为空 |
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
