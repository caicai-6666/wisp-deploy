-- wisp-be 增量迁移 001：新增第 6 张业务表 wisp_employee_pins（6 位纯数字 PIN 码摘要存储）
-- 前置条件：
--   1. 已对既有 mysql-data 卷或 wisp 库执行 mysqldump 备份；
--   2. MySQL 版本 8.4 LTS，会话字符集 utf8mb4，默认 UTC 时区。
-- 幂等性：使用 CREATE TABLE IF NOT EXISTS，可安全重复执行。
-- 验证查询：
--   SHOW TABLES LIKE 'wisp_employee_pins';
--   SHOW CREATE TABLE wisp_employee_pins;
-- 安全回滚说明：
--   仅在确认尚未签发任何生产 PIN 且已备份时，方可执行 DROP TABLE wisp_employee_pins；
--   常规回滚建议保留表结构并回退应用版本。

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
