module Graph
  class BlastRadius
    # Inbound DEPENDS_ON from a vulnerable dependency to direct assets, then
    # inbound CALLS* to upstream callers. Traversal is Cypher, not Ruby BFS.
    QUERY = <<~CYPHER.freeze
      MATCH (focus:Asset {pg_id: $asset_pg_id})-[:DEPENDS_ON]->(d:Dependency)
      WHERE ($dependency_pg_id IS NULL OR d.pg_id = $dependency_pg_id)
        AND ($dependency_pg_id IS NOT NULL OR EXISTS { (d)-[:AFFECTED_BY]->(:Vulnerability) })
      MATCH (direct:Asset)-[:DEPENDS_ON]->(d)
      OPTIONAL MATCH (d)-[:AFFECTED_BY]->(v:Vulnerability)
      OPTIONAL MATCH path = (upstream:Asset)-[:CALLS*]->(direct)
      RETURN
        {
          id: 'dep:' + toString(d.pg_id),
          type: 'dependency',
          label: d.name + '@' + coalesce(d.version, '')
        } AS dep_node,
        CASE WHEN v IS NULL THEN NULL ELSE {
          id: 'vuln:' + v.cve_id,
          type: 'vulnerability',
          label: v.cve_id,
          severity: v.severity
        } END AS vuln_node,
        {
          id: 'asset:' + toString(direct.pg_id),
          type: 'asset',
          label: direct.name,
          kind: direct.kind
        } AS direct_node,
        {
          from: 'asset:' + toString(direct.pg_id),
          to: 'dep:' + toString(d.pg_id),
          type: 'DEPENDS_ON'
        } AS depends_edge,
        CASE WHEN v IS NULL THEN NULL ELSE {
          from: 'dep:' + toString(d.pg_id),
          to: 'vuln:' + v.cve_id,
          type: 'AFFECTED_BY'
        } END AS affected_edge,
        [n IN coalesce(nodes(path), []) | {
          id: 'asset:' + toString(n.pg_id),
          type: 'asset',
          label: n.name,
          kind: n.kind
        }] AS caller_nodes,
        [rel IN coalesce(relationships(path), []) | {
          from: 'asset:' + toString(startNode(rel).pg_id),
          to: 'asset:' + toString(endNode(rel).pg_id),
          type: 'CALLS'
        }] AS call_edges
    CYPHER

    def initialize(asset_id:, dependency_id: nil)
      @asset_id = asset_id
      @dependency_id = dependency_id.presence&.to_i
    end

    def call
      records = Graph::Client.read do |tx|
        result = tx.run(
          QUERY,
          { asset_pg_id: @asset_id.to_i, dependency_pg_id: @dependency_id }
        )
        result.respond_to?(:to_a) ? result.to_a : Array(result)
      end

      assemble(records)
    end

    private

    def assemble(records)
      nodes = {}
      edges = {}

      Array(records).each do |record|
        add_node(nodes, field(record, :dep_node))
        add_node(nodes, field(record, :vuln_node))
        add_node(nodes, field(record, :direct_node))
        add_edge(edges, field(record, :depends_edge))
        add_edge(edges, field(record, :affected_edge))
        Array(field(record, :caller_nodes)).each { |node| add_node(nodes, node) }
        Array(field(record, :call_edges)).each { |edge| add_edge(edges, edge) }
      end

      { nodes: nodes.values, edges: edges.values }
    end

    def add_node(nodes, raw)
      node = stringify(raw)
      return if node.blank? || node["id"].blank?

      nodes[node["id"]] = node
    end

    def add_edge(edges, raw)
      edge = stringify(raw)
      return if edge.blank? || edge["from"].blank? || edge["to"].blank?

      edges["#{edge['from']}->#{edge['to']}:#{edge['type']}"] = edge
    end

    def field(record, key)
      return if record.nil?

      if record.respond_to?(:[])
        record[key.to_s] || record[key.to_sym]
      elsif record.respond_to?(key)
        record.public_send(key)
      end
    end

    def stringify(value)
      return if value.nil?
      return value.transform_keys(&:to_s) if value.respond_to?(:transform_keys)
      return value.to_h.transform_keys(&:to_s) if value.respond_to?(:to_h)

      value
    end
  end
end
