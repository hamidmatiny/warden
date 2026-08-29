# Stage 07 — Integration

**Status:** Files wired; operator must run compose / rspec / vitest — pass/fail unverified
**Date:** 2026-08-29

Phase D merged the parallel work in-tree (agents wrote into one workspace). Ingest already enqueued `IndexFindingJob` and `GraphSyncJob`; those classes are the B2/B3 implementations (no remaining no-op). Compose `web` builds the Vue app with `VITE_USE_MSW=false` and same-origin API, then `db:prepare` + `db:seed`.

## Counts from the tree (not from a test run)

| Metric | Count | Source |
|--------|------:|--------|
| ADRs | 2 | `docs/adr/001-*.md`, `002-*.md` |
| Migrations | 6 | `db/migrate/` (5 domain + users) |
| Models | 6 | Asset, Dependency, Vulnerability, Finding, AssetCall, User |
| JSON API endpoints | 8 | register, login, me, ingest, findings index/show/update, blast_radius |
| RSpec example files | 19 | `spec/**/*_spec.rb` |
| RSpec `it` blocks (read) | 116 | models 51 + ingest 10 + search 33 + graph 12 + auth requests 10 |
| Vitest files | 3 | `frontend/src/components/__tests__/` |
| Vitest `it`/`test` (read) | 6 | C1 also reported 6 passed; treat as unverified until you re-run |
| Examples passing | n/a | operator run required |

### RSpec `it` breakdown (file reads)

| Area | `it` |
|------|-----:|
| Model specs (including Shoulda one-liners) | 51 |
| Ingest service + scans request | 10 |
| Search services/jobs + findings request | 33 |
| Graph services/jobs + assets request | 12 |
| Auth request | 10 |

Tagged examples need compose: `:elasticsearch` (findings index), `:neo4j` (blast radius).

## Operator commands (paste the summaries)

```bash
docker compose up --build
# then, with Ruby 3.3 + bundle on the host, or inside web:
bundle exec rspec
cd frontend && npm test
```

Until those outputs exist, do not cite pass counts.

## Compose wiring

- `Dockerfile`: Node stage builds Vue → `/app/public/spa`; Ruby stage serves Rails + those assets
- `bin/docker-entrypoint web`: `db:prepare`, `db:seed`, Puma `:9400`
- `bin/docker-entrypoint worker`: Sidekiq (`search`, `graph`, `default`)
- Seed: Grype-schema `payments_api.json`, `checkout-web` → `payments-api` and `edge-gateway` → `checkout-web` calls, inline index + graph sync

## Intentionally still operator-owned

`bundle`, `rspec`, `npm test`, and `docker compose up` were not treated as successful here. System Ruby on the authoring machine was 2.6.10; the image is Ruby 3.3.
