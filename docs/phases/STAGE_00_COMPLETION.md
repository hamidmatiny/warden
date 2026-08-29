# Stage 00 — ADR gate

**Status:** Complete (documentation only)
**Date:** 2026-08-29

## What landed

- [`docs/adr/001-graph-and-search-stores.md`](../adr/001-graph-and-search-stores.md) — Neo4j 5 + Elasticsearch 8, with rejected alternatives (AGE, OpenSearch, Searchkick, in-Ruby BFS).
- [`docs/adr/index.md`](../adr/index.md) — ADR table; ADR-002 (auth) deferred to Stage 5.

No Rails app, migrations, models, or tests exist yet. Counts below are therefore zero by design, not a missing run.

## Counts (Stage 0)

| Metric | Count | Source |
|--------|------:|--------|
| ADRs | 1 | `docs/adr/001-graph-and-search-stores.md` |
| Migrations | 0 | no app |
| Models | 0 | no app |
| Examples / request specs | 0 | no app |
| Examples passing | n/a | no test run |

## Locked stack (do not silently swap)

| Concern | Choice |
|---------|--------|
| Graph | Neo4j 5 + `neo4j-ruby-driver` |
| Search | Elasticsearch 8 + official `elasticsearch` gem |
| Auth (Stage 5) | Devise + `devise-jwt` |
| Ingest schema | Grype JSON (schema-faithful fixtures; real public CVE IDs) |
| Ports | 9400–9499 |
| Proposed remote | `github.com/hamidmatiny/warden` (not created) |

## Out of scope (stated, not stubbed)

Running Grype in-cluster; multi-tenancy; RBAC beyond an authenticated user; transactional outbox; treating ES/Neo4j as sources of truth.

## Stop

Stage 1 (Rails skeleton + Postgres models/migrations + RSpec model specs) starts only after the operator releases it. Do not generate application code from this completion note.
