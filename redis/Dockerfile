ARG REDIS_VERSION=7-alpine
FROM redis:${REDIS_VERSION}

# 注入无明文密码的基线配置；运行时通过环境变量与启动参数传入 --requirepass。
COPY redis.conf /usr/local/etc/redis/redis.conf
RUN chmod 644 /usr/local/etc/redis/redis.conf
