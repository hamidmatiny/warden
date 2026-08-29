require "rails_helper"

RSpec.describe "API V1 findings", type: :request do
  include_context "api auth"
  include ActiveJob::TestHelper

  def json_body
    JSON.parse(response.body)
  end

  def finding_resource_keys
    %w[
      id status first_detected_at last_seen_at resolved_at
      severity cve_id description source asset dependency
    ]
  end

  describe "GET /api/v1/findings", :elasticsearch do
    before do
      pending "operator: start compose elasticsearch" if ENV["ELASTICSEARCH_URL"].blank?
      skip "operator: start compose elasticsearch" if ENV["ELASTICSEARCH_URL"].blank?
      Search::IndexMapping.reset!
    end

    def index_now(*findings)
      findings.each { |finding| IndexFindingJob.perform_now(finding.id) }
    end

    it "filters by severity through Elasticsearch" do
      critical = create(
        :finding,
        vulnerability: create(:vulnerability, severity: "critical", cve_id: "CVE-2021-44228")
      )
      high = create(
        :finding,
        vulnerability: create(:vulnerability, severity: "high", cve_id: "CVE-2023-38545")
      )
      index_now(critical, high)

      get "/api/v1/findings", params: { severity: "critical" }, headers: api_headers

      expect(response).to have_http_status(:ok)
      ids = json_body.fetch("data").map { |row| row.fetch("id") }
      expect(ids).to eq([critical.id])
      expect(json_body.fetch("meta")).to include("total" => 1, "page" => 1, "per_page" => 25)
    end

    it "filters by status through Elasticsearch" do
      open_finding = create(:finding, status: "open")
      remediated = create(
        :finding,
        status: "remediated",
        resolved_at: Time.utc(2026, 8, 1),
        vulnerability: create(:vulnerability, cve_id: "CVE-2022-22965")
      )
      index_now(open_finding, remediated)

      get "/api/v1/findings", params: { status: "open" }, headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.fetch("data").map { |row| row.fetch("id") }).to eq([open_finding.id])
    end

    it "filters by asset_id through Elasticsearch" do
      payments = create(:asset, name: "payments-api")
      checkout = create(:asset, name: "checkout-web")
      match = create(:finding, dependency: create(:dependency, asset: payments))
      other = create(:finding, dependency: create(:dependency, asset: checkout))
      index_now(match, other)

      get "/api/v1/findings", params: { asset_id: payments.id }, headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.fetch("data").map { |row| row.fetch("id") }).to eq([match.id])
    end

    it "filters by cve_id through Elasticsearch" do
      log4shell = create(
        :finding,
        vulnerability: create(:vulnerability, cve_id: "CVE-2021-44228", severity: "critical")
      )
      spring = create(
        :finding,
        vulnerability: create(:vulnerability, cve_id: "CVE-2022-22965", severity: "critical")
      )
      index_now(log4shell, spring)

      get "/api/v1/findings", params: { cve_id: "CVE-2021-44228" }, headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.fetch("data").map { |row| row.fetch("id") }).to eq([log4shell.id])
    end

    it "full-text searches with multi_match on q" do
      log4j = create(
        :finding,
        vulnerability: create(
          :vulnerability,
          cve_id: "CVE-2021-44228",
          description: "Apache Log4j2 JNDI features do not protect against Log4Shell."
        )
      )
      spring = create(
        :finding,
        vulnerability: create(
          :vulnerability,
          cve_id: "CVE-2022-22965",
          description: "Spring4Shell remote code execution via data binding."
        )
      )
      index_now(log4j, spring)

      get "/api/v1/findings", params: { q: "Log4Shell" }, headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.fetch("data").map { |row| row.fetch("id") }).to eq([log4j.id])
    end

    it "paginates with CONTRACT meta from Elasticsearch totals" do
      findings = 3.times.map do |n|
        create(
          :finding,
          vulnerability: create(:vulnerability, cve_id: format("CVE-2024-%04d", n + 100))
        )
      end
      index_now(*findings)

      get "/api/v1/findings", params: { page: 2, per_page: 2 }, headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.fetch("data").size).to eq(1)
      expect(json_body.fetch("meta")).to eq("total" => 3, "page" => 2, "per_page" => 2)
    end

    it "returns FindingResource objects whose ids came from Elasticsearch" do
      asset = create(:asset, name: "payments-api", kind: "service")
      dependency = create(
        :dependency,
        asset: asset,
        name: "log4j-core",
        version: "2.14.1",
        package_type: "java-archive",
        purl: "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
      )
      vulnerability = create(
        :vulnerability,
        cve_id: "CVE-2021-44228",
        severity: "critical",
        description: "Log4Shell",
        source: "https://nvd.nist.gov/vuln/detail/CVE-2021-44228"
      )
      finding = create(
        :finding,
        dependency: dependency,
        vulnerability: vulnerability,
        first_detected_at: Time.utc(2021, 12, 10),
        last_seen_at: Time.utc(2026, 8, 29)
      )
      index_now(finding)

      get "/api/v1/findings", headers: api_headers

      row = json_body.fetch("data").fetch(0)
      expect(row.keys).to contain_exactly(*finding_resource_keys)
      expect(row.fetch("id")).to eq(finding.id)
      expect(row.fetch("cve_id")).to eq("CVE-2021-44228")
      expect(row.fetch("asset")).to eq("id" => asset.id, "name" => "payments-api", "kind" => "service")
      expect(row.fetch("dependency")).to include(
        "id" => dependency.id,
        "name" => "log4j-core",
        "version" => "2.14.1"
      )
    end

    it "does not list a Postgres-only finding that was never indexed" do
      indexed = create(
        :finding,
        vulnerability: create(:vulnerability, cve_id: "CVE-2021-44228")
      )
      create(
        :finding,
        vulnerability: create(:vulnerability, cve_id: "CVE-2022-22965")
      )
      index_now(indexed)

      get "/api/v1/findings", headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.fetch("data").map { |row| row.fetch("id") }).to eq([indexed.id])
      expect(json_body.dig("meta", "total")).to eq(1)
    end
  end

  describe "GET /api/v1/findings/:id" do
    it "returns a FindingResource from Postgres" do
      asset = create(:asset, name: "payments-api", kind: "service")
      dependency = create(
        :dependency,
        asset: asset,
        name: "log4j-core",
        version: "2.14.1",
        package_type: "java-archive",
        purl: "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
      )
      vulnerability = create(
        :vulnerability,
        cve_id: "CVE-2021-44228",
        severity: "critical",
        description: "Log4Shell",
        source: "https://nvd.nist.gov/vuln/detail/CVE-2021-44228"
      )
      finding = create(
        :finding,
        dependency: dependency,
        vulnerability: vulnerability,
        status: "open",
        first_detected_at: Time.utc(2021, 12, 10),
        last_seen_at: Time.utc(2026, 8, 29)
      )

      get "/api/v1/findings/#{finding.id}", headers: api_headers

      expect(response).to have_http_status(:ok)
      row = json_body.fetch("data")
      expect(row.keys).to contain_exactly(*finding_resource_keys)
      expect(row).to include(
        "id" => finding.id,
        "status" => "open",
        "severity" => "critical",
        "cve_id" => "CVE-2021-44228",
        "description" => "Log4Shell"
      )
      expect(row.fetch("asset")).to eq("id" => asset.id, "name" => "payments-api", "kind" => "service")
      expect(row.fetch("dependency")).to include("name" => "log4j-core", "version" => "2.14.1")
    end

    it "returns a not_found error envelope for an unknown id" do
      get "/api/v1/findings/0", headers: api_headers

      expect(response).to have_http_status(:not_found)
      expect(json_body).to eq("error" => { "code" => "not_found", "message" => "Finding not found" })
    end
  end

  describe "PATCH /api/v1/findings/:id" do
    it "sets resolved_at when remediating and enqueues IndexFindingJob" do
      finding = create(:finding, status: "open", resolved_at: nil)

      patch "/api/v1/findings/#{finding.id}",
            params: { finding: { status: "remediated" } }.to_json,
            headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.dig("data", "status")).to eq("remediated")
      expect(json_body.dig("data", "resolved_at")).to be_present
      expect(finding.reload.status).to eq("remediated")
      expect(finding.resolved_at).to be_present
      expect(IndexFindingJob).to have_been_enqueued.with(finding.id).on_queue("search")
    end

    it "sets resolved_at when accepting risk" do
      finding = create(:finding, status: "open")

      patch "/api/v1/findings/#{finding.id}",
            params: { finding: { status: "accepted_risk" } }.to_json,
            headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.dig("data", "status")).to eq("accepted_risk")
      expect(finding.reload.resolved_at).to be_present
      expect(IndexFindingJob).to have_been_enqueued.with(finding.id)
    end

    it "clears resolved_at when reopening and enqueues IndexFindingJob" do
      finding = create(:finding, status: "remediated", resolved_at: Time.utc(2026, 8, 1))

      patch "/api/v1/findings/#{finding.id}",
            params: { finding: { status: "open" } }.to_json,
            headers: api_headers

      expect(response).to have_http_status(:ok)
      expect(json_body.dig("data", "status")).to eq("open")
      expect(json_body.dig("data", "resolved_at")).to be_nil
      expect(finding.reload.status).to eq("open")
      expect(finding.resolved_at).to be_nil
      expect(IndexFindingJob).to have_been_enqueued.with(finding.id).on_queue("search")
    end

    it "rejects a status outside the CONTRACT enum" do
      finding = create(:finding)

      patch "/api/v1/findings/#{finding.id}",
            params: { finding: { status: "ignored" } }.to_json,
            headers: api_headers

      expect(response).to have_http_status(:unprocessable_entity)
      expect(json_body.dig("error", "code")).to eq("validation_failed")
      expect(finding.reload.status).to eq("open")
      expect(IndexFindingJob).not_to have_been_enqueued
    end

    it "returns a not_found error envelope for an unknown id" do
      patch "/api/v1/findings/0",
            params: { finding: { status: "remediated" } }.to_json,
            headers: api_headers

      expect(response).to have_http_status(:not_found)
      expect(json_body).to eq("error" => { "code" => "not_found", "message" => "Finding not found" })
    end
  end
end
