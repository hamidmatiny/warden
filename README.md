# Warden

A small vulnerability-management backend and Vue triage dashboard. Postgres is the system of record. Elasticsearch serves faceted findings search. Neo4j stores a derived graph for blast-radius traversal.

## Stack

| Layer | Choice | Record |
|-------|--------|--------|
| API + SPA shell | Rails 8, Ruby 3.3, port 9400 | — |
| SoR | PostgreSQL 16 | — |
| Search | Elasticsearch 8 | [ADR-001](docs/adr/001-graph-and-search-stores.md) |
| Graph | Neo4j 5 + Cypher | [ADR-001](docs/adr/001-graph-and-search-stores.md) |
| Auth | Devise + JWT Bearer | [ADR-002](docs/adr/002-devise-jwt-auth.md) |
| Jobs | Sidekiq + Redis | — |
| UI | Vue 3 (Composition API), vis-network | [docs/api/CONTRACT.md](docs/api/CONTRACT.md) |

Host ports stay in **9400–9499** so this stack can sit beside PRISM (9100–9199).

## Architecture

```mermaid
flowchart LR
  Scan["Grype-schema JSON"] --> Ingest["POST /api/v1/scans/ingest"]
  Ingest --> PG["PostgreSQL SoR"]
  Ingest --> Redis["Sidekiq"]
  Redis --> ESIdx["IndexFindingJob"]
  Redis --> GraphSync["GraphSyncJob"]
  ESIdx --> ES["Elasticsearch 8"]
  GraphSync --> Neo["Neo4j 5"]
  Vue["Vue dashboard"] --> FindingsAPI["GET /api/v1/findings"]
  Vue --> BlastAPI["GET /api/v1/assets/:id/blast_radius"]
  FindingsAPI --> ES
  BlastAPI --> Neo
  Vue --> PatchAPI["PATCH /api/v1/findings/:id"]
  PatchAPI --> PG
```

Domain: **Asset** has many **Dependencies**; a **Finding** joins a Dependency to a **Vulnerability** (`open` / `remediated` / `accepted_risk`). **AssetCall** (`caller` → `callee`) is the SoR for Neo4j `CALLS` edges.

Graph projection: `(:Asset)-[:DEPENDS_ON]->(:Dependency)-[:AFFECTED_BY]->(:Vulnerability)` and `(:Asset)-[:CALLS]->(:Asset)`. Blast radius is a Cypher walk (inbound `DEPENDS_ON`, then inbound `CALLS*`), not an ActiveRecord traversal.

Ingest accepts [Grype presenter JSON](https://github.com/anchore/grype) (`source` + `matches[]`). Seed fixtures follow that schema and use public CVE IDs (NVD/OSV). They are **not** claimed as raw `grype` CLI dumps.

## Run with Docker Compose

Needs roughly 1–1.5 GB extra RAM for Elasticsearch + Neo4j.

```bash
docker compose up --build
```

On first start `web` runs `db:prepare` and `db:seed`. Open [http://localhost:9400](http://localhost:9400).

Local demo login (from seed, not a production secret): `op@example.com` / `password123`.

| Host port | Service |
|----------:|---------|
| 9400 | Rails + Vue shell |
| 9417 | Vite only if you run the frontend standalone |
| 9420 | Elasticsearch |
| 9432 | PostgreSQL |
| 9467 | Neo4j Bolt |
| 9474 | Neo4j HTTP |
| 9479 | Redis |

`GET /up` is unauthenticated. All `/api/v1/*` routes except register/login require `Authorization: Bearer <jwt>`.

## Run the frontend standalone (MSW)

```bash
cd frontend
cp .env.example .env
npm install
npm run dev
```

MSW is on unless `VITE_USE_MSW=false`. To hit a host Rails process instead:

```bash
VITE_USE_MSW=false VITE_API_BASE_URL=http://localhost:9400 npm run dev
```

## Tests (operator-run)

Ruby 3.3, Postgres on `localhost:9432`, and (for tagged specs) Elasticsearch `:9420` and Neo4j Bolt `:9467`.

```bash
bundle install
bin/rails db:create db:migrate
bundle exec rspec
cd frontend && npm test
```

Do not cite pass/fail counts until those commands have been run and the summaries saved. File-level example counts (unread as pass/fail) are in [docs/phases/STAGE_07_INTEGRATION.md](docs/phases/STAGE_07_INTEGRATION.md).

## API

See [docs/api/CONTRACT.md](docs/api/CONTRACT.md).

- `POST /api/v1/scans/ingest` — Grype JSON, idempotent upsert, enqueues index + graph jobs
- `GET /api/v1/findings` — Elasticsearch `bool` + `filter` / `multi_match`
- `GET|PATCH /api/v1/findings/:id` — detail and status workflow
- `GET /api/v1/assets/:id/blast_radius` — Neo4j Cypher
- `POST /api/v1/auth/register` · `POST /api/v1/auth/login`

## What this demonstrates

| Area | What is in the repo |
|------|---------------------|
| Rails backend | API-mode controllers, service objects, Sidekiq jobs, RSpec model / request / service specs |
| PostgreSQL | Assets, dependencies, vulnerabilities, findings, asset-to-asset calls as the system of record |
| Elasticsearch | Findings index, real `bool` query on `GET /api/v1/findings`, no `LIKE` primary path |
| Graph database | Neo4j projection + Cypher blast-radius traversal |
| Application security | Ingest of an SCA scan schema, finding triage statuses, blast radius across callers |
| Vue.js | Findings table and filters, detail + status PATCH, vis-network graph of the blast-radius payload |

Out of scope (stated, not stubbed): running Grype inside the cluster; multi-tenancy; RBAC beyond one authenticated user; treating Elasticsearch or Neo4j as authoritative.

## ADRs

- [ADR-001](docs/adr/001-graph-and-search-stores.md) — Neo4j + Elasticsearch
- [ADR-002](docs/adr/002-devise-jwt-auth.md) — Devise + JWT
