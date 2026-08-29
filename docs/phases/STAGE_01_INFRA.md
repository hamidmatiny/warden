# Stage 01 — Local compose stack

**Status:** Files written (operator brings the stack up)
**Date:** 2026-08-29
**ADR:** [ADR-001](../adr/001-graph-and-search-stores.md)

This stage is infrastructure only. No Rails app, Vue app, or Gemfile is created here. `web` / `worker` images build from the repo `Dockerfile` once A1 lands a `Gemfile`.

**Operator owns runtime.** `docker compose up` was not run as part of writing these files. A YAML parse (`docker compose config` when the CLI is present, otherwise a PyYAML load) only checks that `docker-compose.yml` is structurally valid — it does not mean Postgres, Elasticsearch, or Neo4j accepted connections.

## Services

| Service | Image / build | Role |
|---------|---------------|------|
| `postgres` | `postgres:16-alpine` | System of record |
| `redis` | `redis:7-alpine` | Sidekiq broker |
| `elasticsearch` | `docker.elastic.co/elasticsearch/elasticsearch:8.15.3` | Findings search (single-node, `xpack.security.enabled=false`) |
| `neo4j` | `neo4j:5-community` | Blast-radius graph (`NEO4J_AUTH=neo4j/warden-dev`) |
| `web` | `build: .` | Rails (`bundle exec rails server -b 0.0.0.0 -p 9400`) |
| `worker` | `build: .` | Sidekiq (`bundle exec sidekiq`) |

Vite is **not** a compose service in v1. The frontend dev server, when added later, is expected on host port **9417**.

`web` and `worker` wait on healthy `postgres` and `redis`, and on healthy `elasticsearch` (`GET /_cluster/health` green or yellow) and `neo4j` (`cypher-shell RETURN 1`) when those probes succeed.

Named volumes persist `postgres`, `elasticsearch`, and `neo4j` data across restarts.

## Ports (host → container)

| Concern | Host | Container |
|---------|-----:|----------:|
| Rails / `web` | 9400 | 9400 |
| Vite (documented only) | 9417 | — |
| Elasticsearch HTTP | 9420 | 9200 |
| Postgres | 9432 | 5432 |
| Neo4j Bolt | 9467 | 7687 |
| Neo4j HTTP | 9474 | 7474 |
| Redis | 9479 | 6379 |

Host binds stay in **9400–9499** so Warden can sit beside PRISM (9100–9199).

## Environment

Compose injects in-network URLs into `web` / `worker` (`postgres`, `redis`, `elasticsearch`, `neo4j` hostnames). `.env.example` lists the same variables with **localhost + published ports** for a Rails process on the host.

`SECRET_KEY_BASE=dev-insecure-warden` is local-demo only.

## Caveats

- **RAM:** Elasticsearch heap is capped at 512m (`ES_JAVA_OPTS`). Neo4j Community still typically wants several hundred MB on top. ADR-001’s estimate of ~1–1.5 GB extra vs a Postgres-only search/graph path is the expected laptop cost. If the machine is already tight, start data stores first and expect ES/Neo4j healthchecks to take 40s+ (`start_period`).
- **Image build:** `Dockerfile` runs `bundle install` after `COPY Gemfile* ./`. A missing `Gemfile` is A1’s problem; infra files still declare that copy.
- **Security off:** ES security is disabled for the local demo. Neo4j uses a published password. Do not expose these ports beyond the laptop.
- **Eventual consistency:** Ingest still returns after enqueue (ADR-001). Compose health only means the stores accept connections, not that indexes or graph projections exist.

## Files in this stage

- `Dockerfile`
- `docker-compose.yml`
- `.dockerignore`
- `.env.example`
- `docs/phases/STAGE_01_INFRA.md` (this file)
