require "rails_helper"

RSpec.describe Graph::Sync do
  def capture_writes
    seen = []
    allow(Graph::Client).to receive(:write) do |&block|
      tx = double("neo4j-tx")
      allow(tx).to receive(:run) do |cypher, params = {}|
        seen << { cypher: cypher, params: params }
        nil
      end
      block.call(tx)
    end
    seen
  end

  describe "Cypher" do
    it "MERGEs Asset, Dependency, and Vulnerability on pg_id / cve_id" do
      expect(described_class::MERGE_ASSET).to include("MERGE (a:Asset {pg_id: $pg_id})")
      expect(described_class::MERGE_DEPS).to include("MERGE (d:Dependency {pg_id: row.pg_id})")
      expect(described_class::MERGE_DEPS).to include("DEPENDS_ON")
      expect(described_class::MERGE_VULNS).to include("MERGE (v:Vulnerability {cve_id: row.cve_id})")
      expect(described_class::MERGE_VULNS).to include("AFFECTED_BY")
      expect(described_class::MERGE_CALLS).to include("MERGE (caller)-[:CALLS]->(callee)")
    end
  end

  describe "#call" do
    it "projects payments-api, log4j-core, CVE-2021-44228, and incoming CALLS" do
      payments = create(:asset, name: "payments-api", kind: "service")
      checkout = create(:asset, name: "checkout-bff", kind: "service")
      create(:asset_call, caller: checkout, callee: payments)
      log4j = create(
        :dependency,
        asset: payments,
        name: "log4j-core",
        version: "2.14.1",
        package_type: "java-archive",
        purl: "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
      )
      log4shell = create(:vulnerability, cve_id: "CVE-2021-44228", severity: "critical")
      create(:finding, dependency: log4j, vulnerability: log4shell)

      seen = capture_writes
      described_class.new(asset_id: payments.id).call

      asset_write = seen.find { |row| row[:cypher] == described_class::MERGE_ASSET }
      expect(asset_write[:params]).to include(pg_id: payments.id, name: "payments-api", kind: "service")

      dep_write = seen.find { |row| row[:cypher] == described_class::MERGE_DEPS }
      expect(dep_write[:params][:deps]).to include(
        hash_including(
          pg_id: log4j.id,
          name: "log4j-core",
          version: "2.14.1",
          purl: "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
        )
      )

      vuln_write = seen.find { |row| row[:cypher] == described_class::MERGE_VULNS }
      expect(vuln_write[:params][:vulns]).to include(
        hash_including(
          dependency_pg_id: log4j.id,
          cve_id: "CVE-2021-44228",
          severity: "critical"
        )
      )

      call_write = seen.find { |row| row[:cypher] == described_class::MERGE_CALLS }
      expect(call_write[:params][:calls]).to include(
        hash_including(
          caller_pg_id: checkout.id,
          caller_name: "checkout-bff",
          callee_pg_id: payments.id,
          callee_name: "payments-api"
        )
      )
    end

    it "is a no-op when the asset is missing from Postgres" do
      seen = capture_writes

      expect(described_class.new(asset_id: 9_999_999).call).to be_nil
      expect(seen).to be_empty
    end
  end
end
