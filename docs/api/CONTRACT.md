# Warden API contract (v1)

Base URL (compose): `http://localhost:9400`
All `/api/v1/*` routes except auth and `GET /up` require
`Authorization: Bearer <jwt>`.
Content-Type: `application/json`.

Error envelope (all 4xx/5xx):

```json
{ "error": { "code": "<snake_case>", "message": "<human>" } }
```

Common codes: `unauthorized`, `forbidden`, `not_found`,
`validation_failed`, `unprocessable`.

Enums (stored lowercase):

- finding.status: `open` | `remediated` | `accepted_risk`
- vulnerability.severity: `critical` | `high` | `medium` | `low` | `negligible` | `unknown`
- asset.kind: `repo` | `service` | `host`

## POST /api/v1/auth/register

## POST /api/v1/auth/login

Request:

```json
{ "user": { "email": "op@example.com", "password": "..." } }
```

Response 200/201:

```json
{ "data": { "email": "op@example.com", "token": "<jwt>" } }
```

Token also in `Authorization` response header (devise-jwt).

## POST /api/v1/scans/ingest

Grype presenter JSON (not a custom schema). Required: `source.target` (asset name), `matches[]` with `vulnerability.id`, `vulnerability.severity`, `artifact.name`, `artifact.version`. Optional: `vulnerability.description`, `vulnerability.dataSource`, `artifact.purl`, `artifact.type`, `artifact.language`, `source.type`.

Idempotency: unique Finding on `(dependency_id, vulnerability_id)` where Dependency is unique on `(asset_id, name, version, package_type)` and Vulnerability is unique on `cve_id`. Re-ingest updates `last_seen_at` and does **not** change `status`. New matches create `open` findings.

Response 202:

```json
{
  "data": {
    "asset": { "id": 1, "name": "payments-api", "kind": "service" },
    "ingested": {
      "dependencies": 2,
      "vulnerabilities": 2,
      "findings_created": 2,
      "findings_updated": 0
    }
  }
}
```

Jobs enqueued after commit: `IndexFindingJob` (search), `GraphSyncJob` (graph). Ingest returns after enqueue, not after ES/Neo4j sync (ADR-001).

## GET /api/v1/findings

Query (all optional): `severity`, `status`, `asset_id`, `cve_id`, `q`, `page`, `per_page`.

Backed by Elasticsearch `bool` + `filter` (and `multi_match` for `q`). Not Postgres `LIKE`.

Response 200:

```json
{
  "data": [ ],
  "meta": { "total": 12, "page": 1, "per_page": 25 }
}
```

Each element of `data` is a FindingResource (below).

## GET /api/v1/findings/:id

Response 200:

```json
{ "data": { } }
```

`data` is a FindingResource.

## PATCH /api/v1/findings/:id

Request:

```json
{ "finding": { "status": "remediated" } }
```

Sets `resolved_at` when moving to `remediated` or `accepted_risk`; clears it when reopening. Re-indexes the finding. Response 200: `{ "data": { /* FindingResource */ } }`.

### FindingResource

```json
{
  "id": 1,
  "status": "open",
  "first_detected_at": "2021-12-10T00:00:00Z",
  "last_seen_at": "2026-08-29T00:00:00Z",
  "resolved_at": null,
  "severity": "critical",
  "cve_id": "CVE-2021-44228",
  "description": "...",
  "source": "https://nvd.nist.gov/vuln/detail/CVE-2021-44228",
  "asset": { "id": 1, "name": "payments-api", "kind": "service" },
  "dependency": {
    "id": 1,
    "name": "log4j-core",
    "version": "2.14.1",
    "package_type": "java-archive",
    "purl": "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
  }
}
```

## GET /api/v1/assets/:id/blast_radius

Optional query: `dependency_id` (start from that dep; default = all vulnerable deps on the asset).

Cypher in Neo4j: inbound `DEPENDS_ON` from the dependency to direct assets, then inbound `CALLS*` to upstream assets. Not an ActiveRecord walk.

Response 200:

```json
{
  "data": {
    "asset": { "id": 1, "name": "payments-api", "kind": "service" },
    "nodes": [
      { "id": "asset:1", "type": "asset", "label": "payments-api", "kind": "service" },
      { "id": "dep:1", "type": "dependency", "label": "log4j-core@2.14.1" },
      { "id": "vuln:CVE-2021-44228", "type": "vulnerability", "label": "CVE-2021-44228", "severity": "critical" }
    ],
    "edges": [
      { "from": "asset:1", "to": "dep:1", "type": "DEPENDS_ON" },
      { "from": "dep:1", "to": "vuln:CVE-2021-44228", "type": "AFFECTED_BY" },
      { "from": "asset:2", "to": "asset:1", "type": "CALLS" }
    ]
  }
}
```

## GET /up

Unauthenticated Rails health. Not part of the Vue client.
