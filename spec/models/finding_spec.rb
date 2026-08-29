require "rails_helper"

RSpec.describe Finding, type: :model do
  subject { create(:finding) }

  it { is_expected.to belong_to(:dependency) }
  it { is_expected.to belong_to(:vulnerability) }
  it { is_expected.to validate_uniqueness_of(:dependency_id).scoped_to(:vulnerability_id) }
  it { is_expected.to validate_inclusion_of(:status).in_array(%w[open remediated accepted_risk]) }

  it "is unique on dependency and vulnerability" do
    finding = create(:finding)
    duplicate = build(:finding, dependency: finding.dependency, vulnerability: finding.vulnerability)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:dependency_id]).to include("has already been taken")
  end

  it "rejects a status outside the enum" do
    finding = build(:finding, status: "ignored")

    expect(finding).not_to be_valid
    expect(finding.errors[:status]).to be_present
  end

  it "delegates asset to the dependency" do
    asset = create(:asset)
    dependency = create(:dependency, asset: asset)
    finding = create(:finding, dependency: dependency)

    expect(finding.asset).to eq(asset)
  end

  it "delegates cve_id to the vulnerability" do
    vulnerability = create(:vulnerability, cve_id: "CVE-2021-44228")
    finding = create(:finding, vulnerability: vulnerability)

    expect(finding.cve_id).to eq("CVE-2021-44228")
  end
end
