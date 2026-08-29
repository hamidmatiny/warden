require "rails_helper"

RSpec.describe Search::FindingResource do
  it "serializes a Finding record into the CONTRACT FindingResource shape" do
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
      last_seen_at: Time.utc(2026, 8, 29),
      resolved_at: nil
    )

    resource = described_class.from_record(finding)

    expect(resource.keys).to contain_exactly(*described_class::CONTRACT_KEYS)
    expect(resource).to include(
      "id" => finding.id,
      "status" => "open",
      "severity" => "critical",
      "cve_id" => "CVE-2021-44228",
      "description" => "Log4Shell",
      "source" => "https://nvd.nist.gov/vuln/detail/CVE-2021-44228",
      "resolved_at" => nil,
      "asset" => { "id" => asset.id, "name" => "payments-api", "kind" => "service" },
      "dependency" => {
        "id" => dependency.id,
        "name" => "log4j-core",
        "version" => "2.14.1",
        "package_type" => "java-archive",
        "purl" => "pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1"
      }
    )
  end

  it "hydrates a FindingResource from Elasticsearch hit fields without Postgres" do
    hit = Search::FindingsQuery::Hit.new(
      finding_id: 9,
      source: {
        "finding_id" => "9",
        "status" => "open",
        "severity" => "high",
        "cve_id" => "CVE-2023-38545",
        "description" => "curl SOCKS overflow",
        "source" => "https://nvd.nist.gov/vuln/detail/CVE-2023-38545",
        "asset_id" => "4",
        "asset_name" => "edge-proxy",
        "asset_kind" => "service",
        "package_name" => "curl",
        "package_version" => "8.3.0",
        "package_type" => "deb",
        "purl" => "pkg:deb/debian/curl@8.3.0",
        "dependency_id" => "7",
        "first_detected_at" => "2023-10-11T00:00:00Z",
        "last_seen_at" => "2026-08-29T00:00:00Z",
        "resolved_at" => nil
      }
    )

    resource = described_class.from_hit(hit)

    expect(resource.keys).to contain_exactly(*described_class::CONTRACT_KEYS)
    expect(resource.fetch("id")).to eq(9)
    expect(resource.fetch("cve_id")).to eq("CVE-2023-38545")
    expect(resource.fetch("asset")).to eq("id" => 4, "name" => "edge-proxy", "kind" => "service")
    expect(resource.fetch("dependency")).to include("id" => 7, "name" => "curl", "version" => "8.3.0")
  end
end
