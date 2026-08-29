require "rails_helper"

RSpec.describe Ingest::GrypeScan do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:payload) do
    JSON.parse(Rails.root.join("spec/fixtures/files/grype/payments_api.json").read)
  end

  before do
    ActiveJob::Base.queue_adapter = :test
    clear_enqueued_jobs
  end

  describe ".call" do
    it "creates the asset, dependencies, vulnerabilities, and findings on first ingest" do
      result = described_class.call(payload)

      expect(result.fetch("asset")).to include(
        "name" => "payments-api",
        "kind" => "service"
      )
      expect(result.fetch("asset").fetch("id")).to eq(Asset.find_by!(name: "payments-api").id)
      expect(result.fetch("ingested")).to eq(
        "dependencies" => 3,
        "vulnerabilities" => 3,
        "findings_created" => 3,
        "findings_updated" => 0
      )

      expect(Asset.count).to eq(1)
      expect(Dependency.count).to eq(3)
      expect(Vulnerability.count).to eq(3)
      expect(Finding.count).to eq(3)

      asset = Asset.find_by!(name: "payments-api")
      expect(asset.kind).to eq("service")

      log4j = Dependency.find_by!(asset: asset, name: "log4j-core", version: "2.14.1", package_type: "java-archive")
      expect(log4j.purl).to eq("pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1")
      expect(log4j.language).to eq("java")

      curl = Dependency.find_by!(asset: asset, name: "curl", version: "8.3.0")
      expect(curl.package_type).to eq("unknown")

      log4shell = Vulnerability.find_by!(cve_id: "CVE-2021-44228")
      expect(log4shell.severity).to eq("critical")
      expect(log4shell.source).to eq("https://nvd.nist.gov/vuln/detail/CVE-2021-44228")
      expect(log4shell.description).to include("Log4j2")

      spring = Vulnerability.find_by!(cve_id: "CVE-2022-22965")
      expect(spring.severity).to eq("critical")

      curl_vuln = Vulnerability.find_by!(cve_id: "CVE-2023-38545")
      expect(curl_vuln.severity).to eq("high")

      Finding.find_each do |finding|
        expect(finding.status).to eq("open")
        expect(finding.first_detected_at).to be_present
        expect(finding.last_seen_at).to eq(finding.first_detected_at)
        expect(finding.resolved_at).to be_nil
      end
    end

    it "does not duplicate rows on a second ingest and reports findings_updated" do
      described_class.call(payload)
      result = described_class.call(payload)

      expect(result.fetch("ingested")).to eq(
        "dependencies" => 3,
        "vulnerabilities" => 3,
        "findings_created" => 0,
        "findings_updated" => 3
      )
      expect(Asset.count).to eq(1)
      expect(Dependency.count).to eq(3)
      expect(Vulnerability.count).to eq(3)
      expect(Finding.count).to eq(3)
    end

    it "updates last_seen_at and preserves status and resolved_at on re-ingest" do
      first_seen = Time.utc(2026, 8, 29, 12, 0, 0)
      later = Time.utc(2026, 8, 29, 14, 0, 0)

      travel_to(first_seen) { described_class.call(payload) }

      finding = Finding.joins(:vulnerability).find_by!(vulnerabilities: { cve_id: "CVE-2021-44228" })
      finding.update!(status: :remediated, resolved_at: first_seen)
      resolved_at = finding.resolved_at
      first_detected_at = finding.first_detected_at

      travel_to(later) do
        described_class.call(payload)
        finding.reload
        expect(finding.last_seen_at).to eq(Time.current)
      end

      finding.reload
      expect(finding.status).to eq("remediated")
      expect(finding.resolved_at).to eq(resolved_at)
      expect(finding.first_detected_at).to eq(first_detected_at)
    end

    it "enqueues IndexFindingJob for each touched finding and GraphSyncJob once" do
      described_class.call(payload)

      asset = Asset.find_by!(name: "payments-api")
      expect(GraphSyncJob).to have_been_enqueued.with(asset.id).once
      expect(IndexFindingJob).to have_been_enqueued.exactly(3).times
      Finding.find_each do |finding|
        expect(IndexFindingJob).to have_been_enqueued.with(finding.id)
      end
    end

    it "maps source.type to asset kind" do
      {
        "image" => "host",
        "directory" => "repo",
        "code" => "repo",
        "file" => "service",
        nil => "service"
      }.each do |type, kind|
        name = "asset-#{type || "omit"}"
        source = { "target" => name }
        source["type"] = type unless type.nil?

        described_class.call(
          "source" => source,
          "matches" => [
            {
              "vulnerability" => { "id" => "CVE-2021-44228", "severity" => "Low" },
              "artifact" => { "name" => "demo", "version" => "1.0.0" }
            }
          ]
        )

        expect(Asset.find_by!(name: name).kind).to eq(kind)
      end
    end

    it "raises when source.target is missing" do
      expect {
        described_class.call("matches" => [])
      }.to raise_error(Ingest::GrypeScan::ValidationError, /source\.target/)
    end

    it "raises when matches is missing" do
      expect {
        described_class.call("source" => { "target" => "payments-api" })
      }.to raise_error(Ingest::GrypeScan::ValidationError, /matches/)
    end
  end
end
