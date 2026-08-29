# Architecture Decision Records

Short records of the biggest technology choices in Warden. Each ADR states the context, decision, and consequences.

Every `NNN-*.md` ADR in this directory must appear in the table below.

| ID | Title | Status |
|----|-------|--------|
| [001](001-graph-and-search-stores.md) | Neo4j for blast radius, Elasticsearch for findings search | Accepted |
| [002](002-devise-jwt-auth.md) | Devise + devise-jwt Bearer tokens | Accepted |
| [003](003-sidekiq-7-connection-pool.md) | Sidekiq 7.3 and connection_pool 2.5 | Accepted |

ADR-001 closes the Stage 0 store choices (graph + search). ADR-002 locks API auth (Devise + JWT). ADR-003 records the Sidekiq 7 pin forced by neo4j-ruby-driver 4.4.6 on Ruby 3.3.5. New ADRs should be added here before implementation diverges.
