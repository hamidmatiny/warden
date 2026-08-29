require "rails_helper"

RSpec.describe "GET /api/v1/assets/:id/blast_radius", type: :request do
  include_context "api auth"

  def get_blast_radius(asset_id, dependency_id: nil)
    path = "/api/v1/assets/#{asset_id}/blast_radius"
    path += "?dependency_id=#{dependency_id}" if dependency_id
    get path, headers: api_headers
  end

  it "returns 404 when the asset is missing" do
    get_blast_radius(9_999_999)

    expect(response).to have_http_status(:not_found)
    body = JSON.parse(response.body)
    expect(body.dig("error", "code")).to eq("not_found")
    expect(body.dig("error", "message")).to eq("Asset not found")
  end

  it "returns 404 when dependency_id is not on the asset" do
    payments = create(:asset, name: "payments-api", kind: "service")

    get_blast_radius(payments.id, dependency_id: 9_999_999)

    expect(response).to have_http_status(:not_found)
    body = JSON.parse(response.body)
    expect(body.dig("error", "code")).to eq("not_found")
    expect(body.dig("error", "message")).to eq("Dependency not found on asset")
  end

  describe "against Neo4j", :neo4j do
    def seed_log4shell_graph
      payments = create(:asset, name: "payments-api", kind: "service")
      checkout = create(:asset, name: "checkout-bff", kind: "service")
      gateway = create(:asset, name: "mobile-gateway", kind: "service")
      create(:asset_call, caller: checkout, callee: payments)
      create(:asset_call, caller: gateway, callee: checkout)

      log4j = create(
        :dependency,
        asset: payments,
        name: "log4j-core",
        version: "2.14.1",
        package_type: "java-archive",
        purl: "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
      )
      curl = create(
        :dependency,
        asset: payments,
        name: "curl",
        version: "8.3.0",
        package_type: "deb",
        purl: "pkg:deb/debian/curl@8.3.0"
      )
      log4shell = create(:vulnerability, cve_id: "CVE-2021-44228", severity: "critical")
      socks = create(:vulnerability, cve_id: "CVE-2023-38545", severity: "high")
      create(:finding, dependency: log4j, vulnerability: log4shell)
      create(:finding, dependency: curl, vulnerability: socks)

      [payments, checkout, gateway].each { |asset| GraphSyncJob.perform_now(asset.id) }

      { payments: payments, checkout: checkout, gateway: gateway, log4j: log4j, curl: curl }
    end

    before do
      pending "Neo4j is down — :neo4j request spec cannot run the Cypher traversal" unless Graph::Client.available?
    end

    after do
      next unless Graph::Client.available?

      Graph::Client.write do |tx|
        tx.run(
          "MATCH (n) WHERE n.cve_id IN $cves OR n.name IN $names DETACH DELETE n",
          { cves: %w[CVE-2021-44228 CVE-2023-38545],
            names: %w[payments-api checkout-bff mobile-gateway log4j-core curl] }
        )
      end
    end

    it "returns the Log4Shell blast radius via Cypher (DEPENDS_ON + CALLS*)" do
      graph = seed_log4shell_graph
      payments = graph.fetch(:payments)

      get_blast_radius(payments.id)

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      data = body.fetch("data")

      expect(data.fetch("asset")).to eq(
        "id" => payments.id,
        "name" => "payments-api",
        "kind" => "service"
      )
      expect(data.fetch("nodes")).to include(
        hash_including("id" => "asset:#{payments.id}", "type" => "asset", "label" => "payments-api", "kind" => "service"),
        hash_including("id" => "dep:#{graph.fetch(:log4j).id}", "type" => "dependency", "label" => "log4j-core@2.14.1"),
        hash_including(
          "id" => "vuln:CVE-2021-44228",
          "type" => "vulnerability",
          "label" => "CVE-2021-44228",
          "severity" => "critical"
        ),
        hash_including("id" => "asset:#{graph.fetch(:checkout).id}", "label" => "checkout-bff"),
        hash_including("id" => "asset:#{graph.fetch(:gateway).id}", "label" => "mobile-gateway")
      )
      expect(data.fetch("edges")).to include(
        hash_including("from" => "asset:#{payments.id}", "to" => "dep:#{graph.fetch(:log4j).id}", "type" => "DEPENDS_ON"),
        hash_including("from" => "dep:#{graph.fetch(:log4j).id}", "to" => "vuln:CVE-2021-44228", "type" => "AFFECTED_BY"),
        hash_including(
          "from" => "asset:#{graph.fetch(:checkout).id}",
          "to" => "asset:#{payments.id}",
          "type" => "CALLS"
        ),
        hash_including(
          "from" => "asset:#{graph.fetch(:gateway).id}",
          "to" => "asset:#{graph.fetch(:checkout).id}",
          "type" => "CALLS"
        )
      )
    end

    it "scopes the traversal to log4j-core when dependency_id is given" do
      graph = seed_log4shell_graph
      payments = graph.fetch(:payments)
      log4j = graph.fetch(:log4j)

      get_blast_radius(payments.id, dependency_id: log4j.id)

      expect(response).to have_http_status(:ok)
      data = JSON.parse(response.body).fetch("data")
      node_ids = data.fetch("nodes").map { |node| node.fetch("id") }

      expect(node_ids).to include("dep:#{log4j.id}", "vuln:CVE-2021-44228")
      expect(node_ids).not_to include("dep:#{graph.fetch(:curl).id}", "vuln:CVE-2023-38545")
    end
  end
end
