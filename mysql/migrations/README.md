# MySQL 增量迁移规范

本目录用于存放 `wisp-deploy` 纳管的 MySQL 8.4 **已有数据卷**增量迁移脚本与执行说明。部署与升级总览见 [`../../README.md`](../../README.md)，变更历史见 [`../../CHANGELOG.md`](../../CHANGELOG.md)。

---

## 1. 基线脚本与增量迁移边界

- `../init/001-agent-core-schema.sql`（逐字对齐 `agent-core` `schema/mysql.sql`，保留 `utf8mb4_bin` 排序规则）与 `../init/002-wisp-schema.sql`（5 张 `wisp_*` 业务表）**仅在 `mysql-data` 命名卷首次为空初始化时自动执行**，严禁当作升级脚本在已有库上重复自动覆盖。
- 已有数据卷的表结构、索引或字段演进必须沉淀在本目录中并由运维显式执行。

---

## 2. 增量迁移执行原则

1. **命名规范**：按递增序号与小写 kebab-case 命名，例如 `003-add-guidance-index.sql`。
2. **备份前置**：对已有数据卷执行任何迁移前，先完成 `mysqldump` 逻辑备份或命名卷快照，并记录迁移前后的 deploy、后端与前端三方提交号。
3. **显式幂等与回滚说明**：变更脚本需明确前置条件、验证查询（如 `SHOW CREATE TABLE` / `SHOW INDEX`）与安全回滚方案；严禁在生产库直接 `DROP TABLE` 清空台账。
4. **同步记录**：每次新增或执行迁移后，必须同步追加 [`../../CHANGELOG.md`](../../CHANGELOG.md)；严禁在脚本或文档中写入任何真实密码。
