require "rails_helper"

RSpec.describe Graph::BlastRadius do
  describe "QUERY" do
    it "is Cypher that MATCH-es inbound DEPENDS_ON and CALLS, not a Ruby walk" do
      query = described_class::QUERY

      expect(query).to include("MATCH")
      expect(query).to include("CALLS")
      expect(query).to include("DEPENDS_ON")
      expect(query).to include("AFFECTED_BY")
      expect(query).to include("OPTIONAL MATCH path = (upstream:Asset)-[:CALLS*]->(direct)")
    end
  end

  describe "#call" do
    let(:log4j_row) do
      {
        "dep_node" => { "id" => "dep:1", "type" => "dependency", "label" => "log4j-core@2.14.1" },
        "vuln_node" => {
          "id" => "vuln:CVE-2021-44228",
          "type" => "vulnerability",
          "label" => "CVE-2021-44228",
          "severity" => "critical"
        },
        "direct_node" => { "id" => "asset:1", "type" => "asset", "label" => "payments-api", "kind" => "service" },
        "depends_edge" => { "from" => "asset:1", "to" => "dep:1", "type" => "DEPENDS_ON" },
        "affected_edge" => { "from" => "dep:1", "to" => "vuln:CVE-2021-44228", "type" => "AFFECTED_BY" },
        "caller_nodes" => [
          { "id" => "asset:4", "type" => "asset", "label" => "checkout-bff", "kind" => "service" },
          { "id" => "asset:5", "type" => "asset", "label" => "mobile-gateway", "kind" => "service" }
        ],
        "call_edges" => [
          { "from" => "asset:4", "to" => "asset:1", "type" => "CALLS" },
          { "from" => "asset:5", "to" => "asset:4", "type" => "CALLS" }
        ]
      }
    end

    it "maps Cypher records into the CONTRACT blast-radius envelope" do
      tx = double("neo4j-tx")
      allow(tx).to receive(:run).with(
        described_class::QUERY,
        { asset_pg_id: 1, dependency_pg_id: nil }
      ).and_return([log4j_row])
      allow(Graph::Client).to receive(:read).and_yield(tx).and_return([log4j_row])

      result = described_class.new(asset_id: 1).call

      expect(result[:nodes]).to include(
        hash_including("id" => "asset:1", "type" => "asset", "label" => "payments-api", "kind" => "service"),
        hash_including("id" => "dep:1", "type" => "dependency", "label" => "log4j-core@2.14.1"),
        hash_including(
          "id" => "vuln:CVE-2021-44228",
          "type" => "vulnerability",
          "label" => "CVE-2021-44228",
          "severity" => "critical"
        ),
        hash_including("id" => "asset:4", "label" => "checkout-bff"),
        hash_including("id" => "asset:5", "label" => "mobile-gateway")
      )
      expect(result[:edges]).to include(
        { "from" => "asset:1", "to" => "dep:1", "type" => "DEPENDS_ON" },
        { "from" => "dep:1", "to" => "vuln:CVE-2021-44228", "type" => "AFFECTED_BY" },
        { "from" => "asset:4", "to" => "asset:1", "type" => "CALLS" },
        { "from" => "asset:5", "to" => "asset:4", "type" => "CALLS" }
      )
    end

    it "passes dependency_id through to Cypher when scoping to log4j-core" do
      tx = double("neo4j-tx")
      allow(tx).to receive(:run).with(
        described_class::QUERY,
        { asset_pg_id: 1, dependency_pg_id: 1 }
      ).and_return([log4j_row])
      allow(Graph::Client).to receive(:read).and_yield(tx).and_return([log4j_row])

      described_class.new(asset_id: 1, dependency_id: "1").call

      expect(tx).to have_received(:run).with(
        described_class::QUERY,
        { asset_pg_id: 1, dependency_pg_id: 1 }
      )
    end
  end
end
