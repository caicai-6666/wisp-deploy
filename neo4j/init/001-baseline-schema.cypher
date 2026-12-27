// 灵犀（Wisp）核心本体图数据库基线 Schema（Neo4j 5.26 Community LTS）
// 说明：
//   1. Neo4j 官方镜像不会在空卷启动时自动执行 .cypher 文件；
//      需在容器首次进入 healthy 状态后，通过 cypher-shell 显式执行一次。
//   2. 本文件全部约束与索引均带 IF NOT EXISTS，可安全重复执行（幂等）。
//   3. 所有约束与索引名称、作用对象与属性顺序与
//      wisp-be/description/architecture/data/ontology-storage.md 逐字对齐。
//   4. 向量索引待 Embedding 模型与向量维度确认后，通过 neo4j/migrations/ 增量创建。

// --- 1. 单属性唯一约束（5 个） ---
CREATE CONSTRAINT ontology_node_id_unique IF NOT EXISTS
FOR (n:OntologyNode) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT ontology_node_scoped_key_unique IF NOT EXISTS
FOR (n:OntologyNode) REQUIRE n.scoped_key IS UNIQUE;

CREATE CONSTRAINT evidence_id_unique IF NOT EXISTS
FOR (e:Evidence) REQUIRE e.id IS UNIQUE;

CREATE CONSTRAINT evidence_scoped_ref_unique IF NOT EXISTS
FOR (e:Evidence) REQUIRE e.scoped_ref IS UNIQUE;

CREATE CONSTRAINT relates_id_unique IF NOT EXISTS
FOR ()-[r:RELATES]-() REQUIRE r.id IS UNIQUE;

// --- 2. 复合性能范围索引（7 个） ---
CREATE INDEX ontology_node_tenant_status_idx IF NOT EXISTS
FOR (n:OntologyNode) ON (n.tenant_id, n.epistemic_status);

CREATE INDEX ontology_node_tenant_kind_idx IF NOT EXISTS
FOR (n:OntologyNode) ON (n.tenant_id, n.kind);

CREATE INDEX ontology_node_tenant_name_idx IF NOT EXISTS
FOR (n:OntologyNode) ON (n.tenant_id, n.canonical_name);

CREATE INDEX evidence_tenant_status_idx IF NOT EXISTS
FOR (e:Evidence) ON (e.tenant_id, e.approval_status);

CREATE INDEX evidence_tenant_channel_idx IF NOT EXISTS
FOR (e:Evidence) ON (e.tenant_id, e.source_channel);

CREATE INDEX relates_tenant_verb_idx IF NOT EXISTS
FOR ()-[r:RELATES]-() ON (r.tenant_id, r.verb);

CREATE INDEX relates_tenant_status_idx IF NOT EXISTS
FOR ()-[r:RELATES]-() ON (r.tenant_id, r.epistemic_status);

// --- 3. 全文索引（1 个） ---
CREATE FULLTEXT INDEX ontology_node_fulltext_idx IF NOT EXISTS
FOR (n:OntologyNode) ON EACH [n.canonical_name, n.summary];
