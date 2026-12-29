ARG MYSQL_VERSION=8.4
FROM mysql:${MYSQL_VERSION}

# 统一服务端字符集、排序规则与 UTC 默认时区。
COPY wisp-mysql.cnf /etc/mysql/conf.d/wisp-mysql.cnf
RUN chmod 644 /etc/mysql/conf.d/wisp-mysql.cnf

# 空卷首次初始化脚本：001 为 agent-core 5 张框架表，002 为 wisp 11 张业务表（合计 16 表）。
COPY init/ /docker-entrypoint-initdb.d/
RUN chmod 0644 /docker-entrypoint-initdb.d/*.sql
