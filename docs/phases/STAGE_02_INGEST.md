# Stage 02 — Grype ingest (B1)

**Status:** Files written; operator must run rspec — counts unverified
**Date:** 2026-08-29

Postgres-backed ingest of Grype presenter JSON. Search and graph jobs are **enqueued only**; both job classes remain NO-OP stubs pending B2/B3. This stage does **not** complete the ingest pipeline.

## Endpoint

| Method | Path | Status | Notes |
|--------|------|--------|-------|
| POST | `/api/v1/scans/ingest` | 202 | Bearer header required by contract; `ApiAuthenticatable` is still a no-op until B4 |
| POST | `/api/v1/scans/ingest` | 422 | `source.target` or `matches` missing — `{ error: { code, message } }` |

Not in this stage: `GET /api/v1/findings`, `PATCH /api/v1/findings/:id`, `GET /api/v1/assets/:id/blast_radius`, auth.

## Behaviour

- Find/create `Asset` by `source.target`. `source.type` map: `image` → `host`, `directory`/`code` → `repo`, else `service`.
- Each match find/creates `Dependency` on `(asset_id, name, version, package_type)` and `Vulnerability` on `cve_id` (severity downcased).
- Find/create `Finding` on `(dependency_id, vulnerability_id)`. New: `open`, `first_detected_at` = `last_seen_at` = now. Existing: bump `last_seen_at` only.
- After the ingest transaction: `IndexFindingJob.perform_later(finding.id)` per touched finding; `GraphSyncJob.perform_later(asset.id)` once. Ingest returns after enqueue (ADR-001).

## Jobs (NO-OP pending B2/B3)

| Job | Queue | This stage | Pending |
|-----|-------|------------|---------|
| `IndexFindingJob` | `search` | enqueue only | B2 writes the Elasticsearch document |
| `GraphSyncJob` | `graph` | enqueue only | B3 writes the Neo4j projection |

Do not treat enqueue as “search works” or “blast radius works”.

## Fixture

`spec/fixtures/files/grype/payments_api.json` is a Grype-**schema** fixture (presenter shape: `source` + `matches[]`), sourced from public NVD/OSV CVE IDs. It is **not** a raw `grype` CLI dump. `source.type` is omitted so `payments-api` is kind `service` (CONTRACT 202 example). Three matches: CVE-2021-44228, CVE-2022-22965, CVE-2023-38545.

## Counts

| Metric | Count | Source |
|--------|------:|--------|
| Endpoints | 1 | `POST /api/v1/scans/ingest` |
| Service classes | 1 | `Ingest::GrypeScan` |
| Spec example files | 2 | `spec/services/ingest/grype_scan_spec.rb`, `spec/requests/api/v1/scans_spec.rb` |
| Spec examples (from reading files) | 10 | 7 `it` in the service spec + 3 `it` in the request spec |
| Examples passing | n/a | not run |

operator must run bundle/rspec — counts unverified

## Files created / replaced

- `app/services/ingest/grype_scan.rb`
- `app/controllers/api/v1/scans_controller.rb`
- `config/routes/api_v1_scans.rb` (replaced comment-only file)
- `spec/services/ingest/grype_scan_spec.rb`
- `spec/requests/api/v1/scans_spec.rb`
- `spec/fixtures/files/grype/payments_api.json`
- `spec/fixtures/files/grype/README.md`
- `docs/phases/STAGE_02_INGEST.md` (this file)

## Intentionally not touched

- `Gemfile`, findings/assets controllers, User/Devise, Elasticsearch/Neo4j services, frontend, Docker, `docs/adr`, `docs/api/CONTRACT.md`
- `app/jobs/index_finding_job.rb`, `app/jobs/graph_sync_job.rb` (declared NO-OP stubs; ingest only enqueues)

## Commands run by this agent

Did **not** run `bundle`, `rspec`, or Docker. Example counts above are from reading `it` blocks in the spec files.
