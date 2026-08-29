require "rails_helper"

RSpec.describe Search::Document do
  it "builds an Elasticsearch document from a finding and its associations" do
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
    finding = create(:finding, dependency: dependency, vulnerability: vulnerability, status: "open")

    document = described_class.from_finding(finding)

    expect(document).to include(
      finding_id: finding.id.to_s,
      status: "open",
      severity: "critical",
      cve_id: "CVE-2021-44228",
      asset_id: asset.id.to_s,
      asset_name: "payments-api",
      asset_kind: "service",
      package_name: "log4j-core",
      package_version: "2.14.1",
      description: "Log4Shell",
      source: "https://nvd.nist.gov/vuln/detail/CVE-2021-44228"
    )
  end
end
