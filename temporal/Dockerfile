ARG TEMPORAL_CLI_VERSION=1.11.0
FROM temporalio/temporal:${TEMPORAL_CLI_VERSION}

# 镜像运行用户为非 root 的 temporal（UID 1000），预先创建 /data 并授权，
# 确保首次挂载空命名卷 temporal-data:/data 可写 SQLite 持久化文件 /data/temporal.db。
USER root
RUN mkdir -p /data && chown temporal:temporal /data
USER temporal
