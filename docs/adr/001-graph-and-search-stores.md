# ADR 001 — Neo4j for blast radius, Elasticsearch for findings search

**Status:** Accepted
**Date:** 2026-08
**Phases:** 0 (this ADR), 3 (search), 4 (graph)

## Context

Warden stores security findings as the system of record in PostgreSQL (Asset, Dependency, Vulnerability, Finding). Two query shapes do not belong in that SoR:

1. **Faceted / full-text triage** — filter findings by severity, status, asset, CVE, and free-text description. Postgres `LIKE` / `tsvector` would work at demo scale and would fake the search requirement.
2. **Blast radius** — from a vulnerable dependency, every reachable asset including upstream service callers. Recursive SQL or an in-Ruby walk would fake the graph requirement.

The stack must stay `docker compose up`-able on a laptop that may already be running PRISM (ports 9100–9199).

## Decision

**Graph: Neo4j 5**, accessed with the official `neo4j-ruby-driver`, queries in Cypher. Postgres remains authoritative; Neo4j is a derived projection updated by `Graphs::SyncJob` after ingest (and on finding status changes that we decide to project). Blast radius is a Cypher traversal (`DEPENDS_ON` + `CALLS*`), not an ActiveRecord walk.

**Search: Elasticsearch 8**, accessed with the official `elasticsearch` Ruby client (not Searchkick). `GET /api/v1/findings` executes a real `bool` + `filter` query against a `findings` index. Documents are written by `Findings::IndexJob`.

Local compose binds Warden to **9400–9499** so this stack can sit beside PRISM.

## Alternatives considered

### Graph

| Option | Why not |
|--------|---------|
| Apache AGE on Postgres | One less container; Cypher-like SQL. AGE’s Ruby story is thin (SQL strings, not a first-class driver), graph and SoR share failure domains, and the portfolio claim would be “Postgres extension” rather than a graph store. Valid if ops budget forbids a fifth container. |
| In-Ruby BFS over ActiveRecord | Fails the acceptance criterion (must be a real graph traversal). |
| RedisGraph / Memgraph | Smaller local footprint; weaker ecosystem and fewer transferable interview artifacts than Neo4j Cypher. |

### Search

| Option | Why not |
|--------|---------|
| OpenSearch 2.x | Apache-2.0, API-close to ES 7. Rejected for v1 because this repo is a local portfolio demo (ELv2 does not constrain distribution) and the Rails ES 8 client + ES 8 image is the path of least friction. Revisit if Warden is ever redistributed or deployed on AWS OpenSearch Service. |
| Postgres `pg_trgm` / `tsvector` | Not Elasticsearch; would violate Stage 3. |
| Searchkick | Hides the query body; weaker evidence that the endpoint is ES-backed. |

## Consequences

**Gains**

- Stage 3 and Stage 4 have an honest implementation target: a query body we can show in request specs against a running ES/Neo4j (compose), not a stub.
- Interview/demo mapping is literal: Rails + Postgres + Elasticsearch + Neo4j + Vue.
- SoR stays simple; search and graph can be rebuilt from Postgres if the derived stores drift.

**Trade-offs (accepted)**

- Five data-plane containers (Rails, Postgres, ES, Neo4j, Redis). ES + Neo4j dominate RAM (~1–1.5 GB extra vs AGE+pg_trgm).
- Eventual consistency: a finding exists in Postgres before it is searchable or in the graph. Ingest API returns after enqueue, not after index/sync complete. Request specs that hit search/graph must wait or run jobs inline.
- Elastic License 2.0 on the ES image — fine for this private-then-public portfolio repo; not a product-distribution decision.
- Neo4j Community in compose; no clustering, no Aura.

## Compliance

- `GET /api/v1/findings` must send a query to Elasticsearch and must not fall back to `Finding.where(...)` as the primary path.
- `GET /api/v1/assets/:id/blast_radius` must execute Cypher via `neo4j-ruby-driver`.
- No “TODO: connect ES later” in merged stage completions.
- New store choices require a new ADR; do not silently swap OpenSearch or AGE.
