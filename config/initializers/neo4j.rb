# Neo4j is a derived projection (ADR-001). Postgres remains the system of record.
# The gem is require: false in the Gemfile; blast-radius and Graph::Sync load it here.

require "neo4j/driver"

module Warden
  module Neo4jConfig
    URL = ENV.fetch("NEO4J_URL", "bolt://localhost:9467")
    USERNAME = ENV.fetch("NEO4J_USERNAME", "neo4j")
    PASSWORD = ENV.fetch("NEO4J_PASSWORD", "warden-dev")
  end
end

# Do not verify connectivity at boot — compose/host Neo4j may still be starting.
# Graph::Client constructs the driver lazily and closes it on process exit.
at_exit do
  Graph::Client.close if defined?(Graph::Client)
end
