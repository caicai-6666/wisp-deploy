ARG NEO4J_VERSION=5.26-community
FROM neo4j:${NEO4J_VERSION}

# 离线预装镜像内置的 APOC Core JAR，避免启动期通过 NEO4J_PLUGINS 联网下载。
# 若上游镜像未提供 apoc-*-core.jar，构建阶段必须显式失败。
RUN set -eu; \
    matches="$(ls /var/lib/neo4j/labs/apoc-*-core.jar 2>/dev/null || true)"; \
    if [ -z "${matches}" ]; then \
      echo "ERROR: 未在 /var/lib/neo4j/labs/ 找到 apoc-*-core.jar" >&2; \
      exit 1; \
    fi; \
    for jar in ${matches}; do \
      cp -f "${jar}" /var/lib/neo4j/plugins/; \
    done; \
    chown neo4j:neo4j /var/lib/neo4j/plugins/apoc-*-core.jar

# 基线 Schema 脚本随镜像只读内置，供首次 healthy 启动后经 cypher-shell 显式执行。
COPY --chown=neo4j:neo4j init/ /opt/wisp-neo4j/init/
RUN chmod 0755 /opt/wisp-neo4j/init && chmod 0444 /opt/wisp-neo4j/init/*.cypher
