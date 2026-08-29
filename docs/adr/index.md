# Architecture Decision Records

Short records of the biggest technology choices in Warden. Each ADR states the context, decision, and consequences.

Every `NNN-*.md` ADR in this directory must appear in the table below.

| ID | Title | Status |
|----|-------|--------|
| [001](001-graph-and-search-stores.md) | Neo4j for blast radius, Elasticsearch for findings search | Accepted |

ADR-001 closes the Stage 0 store choices (graph + search). Auth (Devise + JWT) is deferred to Stage 5 as ADR-002. New ADRs should be added here before implementation diverges.
