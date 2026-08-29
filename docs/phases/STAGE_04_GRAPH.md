# Stage 04 — Neo4j blast radius (B3)

**Status:** Files written; operator must run rspec — counts unverified
**Date:** 2026-08-29

Neo4j is a **derived projection**. Postgres remains the system of record (ADR-001). Blast radius is a **Cypher** traversal (`DEPENDS_ON` + inbound `CALLS*`) via `neo4j-ruby-driver`, not an ActiveRecord walk and not a Ruby BFS. `GraphSyncJob` is no longer a no-op.

## Endpoint

| Method | Path | Status | Notes |
|--------|------|--------|-------|
| GET | `/api/v1/assets/:id/blast_radius` | 200 | Optional `dependency_id`. Postgres lookup for asset/dep existence only; traversal is Cypher |
| GET | `/api/v1/assets/:id/blast_radius` | 404 | Missing asset, or `dependency_id` not on that asset |

No silent ActiveRecord fallback in the controller if Neo4j is down.

## Graph shape

```
(:Asset {pg_id, name, kind})-[:DEPENDS_ON]->(:Dependency {pg_id, name, version, purl})
(:Dependency)-[:AFFECTED_BY]->(:Vulnerability {cve_id, severity})
(:Asset)-[:CALLS]->(:Asset)
```

MERGE keys: `Asset.pg_id`, `Dependency.pg_id`, `Vulnerability.cve_id`.

## Cypher path

1. Ingest (or any writer) enqueues `GraphSyncJob.perform_later(asset.id)`.
2. `GraphSyncJob#perform` calls `Graph::Sync` — MERGE/SET the asset, its dependencies, findings→vulnerabilities, and outgoing/incoming `CALLS`.
3. `GET /api/v1/assets/:id/blast_radius` loads the asset (and optional dep) from Postgres, then `Graph::BlastRadius` runs:

```
MATCH (focus:Asset {pg_id: $asset_pg_id})-[:DEPENDS_ON]->(d:Dependency)
WHERE … vulnerable deps (or the given dependency_id)
MATCH (direct:Asset)-[:DEPENDS_ON]->(d)
OPTIONAL MATCH (d)-[:AFFECTED_BY]->(v:Vulnerability)
OPTIONAL MATCH path = (upstream:Asset)-[:CALLS*]->(direct)
```

Default start set: all deps of the asset that have `AFFECTED_BY`. With `dependency_id`: that dep only.

Driver: `neo4j-ruby-driver` (`require: false` in the Gemfile; loaded from `config/initializers/neo4j.rb`).
ENV: `NEO4J_URL` default `bolt://localhost:9467`, `NEO4J_USERNAME` `neo4j`, `NEO4J_PASSWORD` `warden-dev`.

## Counts

| Metric | Count | Source |
|--------|------:|--------|
| Endpoints | 1 | `GET /api/v1/assets/:id/blast_radius` |
| Service classes | 3 | `Graph::Client`, `Graph::Sync`, `Graph::BlastRadius` |
| Spec example files | 4 | `spec/services/graph/blast_radius_spec.rb`, `spec/services/graph/sync_spec.rb`, `spec/jobs/graph_sync_job_spec.rb`, `spec/requests/api/v1/assets_spec.rb` |
| Spec examples (from reading files) | 12 | 3 + 3 + 2 + 4 `it` blocks |
| Examples passing | n/a | not run |

operator must run bundle/rspec — counts unverified

Request examples tagged `:neo4j` **pending** with `Neo4j is down` when Bolt is unreachable. They do not fall back to Postgres.

## Files created / replaced

- `config/initializers/neo4j.rb` (created)
- `app/services/graph/client.rb`
- `app/services/graph/sync.rb`
- `app/services/graph/blast_radius.rb`
- `app/jobs/graph_sync_job.rb` (replaced no-op stub)
- `app/controllers/api/v1/assets_controller.rb`
- `config/routes/api_v1_assets.rb` (replaced comment-only file)
- `spec/services/graph/blast_radius_spec.rb`
- `spec/services/graph/sync_spec.rb`
- `spec/jobs/graph_sync_job_spec.rb`
- `spec/requests/api/v1/assets_spec.rb`
- `docs/phases/STAGE_04_GRAPH.md` (this file)

## Intentionally not touched

- ingest, `findings_controller`, `search/*`, User/Devise, Gemfile, frontend, Docker, `CONTRACT.md`, `config/routes.rb`, `index_finding_job.rb`

## Commands run by this agent

Did **not** run `bundle`, `rspec`, or Docker. Example counts above are from reading `it` blocks in the spec files.
