module Graph
  class Sync
    MERGE_ASSET = <<~CYPHER.freeze
      MERGE (a:Asset {pg_id: $pg_id})
      SET a.name = $name, a.kind = $kind
    CYPHER

    CLEAR_EDGES = <<~CYPHER.freeze
      MATCH (a:Asset {pg_id: $pg_id})
      OPTIONAL MATCH (a)-[dep_rel:DEPENDS_ON]->(d:Dependency)
      OPTIONAL MATCH (d)-[aff:AFFECTED_BY]->(:Vulnerability)
      OPTIONAL MATCH (a)-[out:CALLS]->(:Asset)
      OPTIONAL MATCH (:Asset)-[inc:CALLS]->(a)
      DELETE dep_rel, aff, out, inc
    CYPHER

    MERGE_DEPS = <<~CYPHER.freeze
      UNWIND $deps AS row
      MATCH (a:Asset {pg_id: $asset_pg_id})
      MERGE (d:Dependency {pg_id: row.pg_id})
      SET d.name = row.name, d.version = row.version, d.purl = row.purl
      MERGE (a)-[:DEPENDS_ON]->(d)
    CYPHER

    MERGE_VULNS = <<~CYPHER.freeze
      UNWIND $vulns AS row
      MATCH (d:Dependency {pg_id: row.dependency_pg_id})
      MERGE (v:Vulnerability {cve_id: row.cve_id})
      SET v.severity = row.severity
      MERGE (d)-[:AFFECTED_BY]->(v)
    CYPHER

    MERGE_CALLS = <<~CYPHER.freeze
      UNWIND $calls AS row
      MERGE (caller:Asset {pg_id: row.caller_pg_id})
      SET caller.name = row.caller_name, caller.kind = row.caller_kind
      MERGE (callee:Asset {pg_id: row.callee_pg_id})
      SET callee.name = row.callee_name, callee.kind = row.callee_kind
      MERGE (caller)-[:CALLS]->(callee)
    CYPHER

    CONSTRAINTS = [
      "CREATE CONSTRAINT asset_pg_id IF NOT EXISTS FOR (n:Asset) REQUIRE n.pg_id IS UNIQUE",
      "CREATE CONSTRAINT dependency_pg_id IF NOT EXISTS FOR (n:Dependency) REQUIRE n.pg_id IS UNIQUE",
      "CREATE CONSTRAINT vulnerability_cve_id IF NOT EXISTS FOR (n:Vulnerability) REQUIRE n.cve_id IS UNIQUE"
    ].freeze

    def initialize(asset_id:)
      @asset_id = asset_id
    end

    def call
      asset = Asset.includes(
        dependencies: { findings: :vulnerability },
        outgoing_calls: :callee,
        incoming_calls: :caller
      ).find_by(id: @asset_id)
      return if asset.nil?

      deps, vulns, calls = projection_rows(asset)

      # Neo4j 5 rejects data writes in the same transaction as schema changes.
      ensure_constraints!

      Graph::Client.write do |tx|
        tx.run(MERGE_ASSET, { pg_id: asset.id, name: asset.name, kind: asset.kind })
        tx.run(CLEAR_EDGES, { pg_id: asset.id })
        tx.run(MERGE_DEPS, { asset_pg_id: asset.id, deps: deps }) if deps.any?
        tx.run(MERGE_VULNS, { vulns: vulns }) if vulns.any?
        tx.run(MERGE_CALLS, { calls: calls }) if calls.any?
      end

      true
    end

    private

    def ensure_constraints!
      Graph::Client.write do |tx|
        CONSTRAINTS.each { |cypher| tx.run(cypher) }
      end
    end

    def projection_rows(asset)
      deps = asset.dependencies.map do |dependency|
        {
          pg_id: dependency.id,
          name: dependency.name,
          version: dependency.version,
          purl: dependency.purl
        }
      end

      vulns = asset.dependencies.flat_map do |dependency|
        dependency.findings.filter_map do |finding|
          vulnerability = finding.vulnerability
          next unless vulnerability

          {
            dependency_pg_id: dependency.id,
            cve_id: vulnerability.cve_id,
            severity: vulnerability.severity
          }
        end
      end

      calls = []
      asset.outgoing_calls.each do |edge|
        calls << call_row(caller: asset, callee: edge.callee)
      end
      asset.incoming_calls.each do |edge|
        calls << call_row(caller: edge.caller, callee: asset)
      end

      [deps, vulns, calls]
    end

    def call_row(caller:, callee:)
      {
        caller_pg_id: caller.id,
        caller_name: caller.name,
        caller_kind: caller.kind,
        callee_pg_id: callee.id,
        callee_name: callee.name,
        callee_kind: callee.kind
      }
    end
  end
end
