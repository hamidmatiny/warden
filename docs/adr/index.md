# Architecture Decision Records

Short records of the biggest technology choices in Warden. Each ADR states the context, decision, and consequences.

Every `NNN-*.md` ADR in this directory must appear in the table below.

| ID | Title | Status |
|----|-------|--------|
| [001](001-graph-and-search-stores.md) | Neo4j for blast radius, Elasticsearch for findings search | Accepted |
| [002](002-devise-jwt-auth.md) | Devise + devise-jwt Bearer tokens | Accepted |

ADR-001 closes the Stage 0 store choices (graph + search). ADR-002 locks API auth (Devise + JWT). New ADRs should be added here before implementation diverges.
