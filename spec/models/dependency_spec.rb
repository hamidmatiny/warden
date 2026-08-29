require "rails_helper"

RSpec.describe Dependency, type: :model do
  subject { create(:dependency) }

  it { is_expected.to belong_to(:asset) }
  it { is_expected.to have_many(:findings) }
  it { is_expected.to have_many(:vulnerabilities).through(:findings) }
  it { is_expected.to validate_uniqueness_of(:asset_id).scoped_to(:name, :version, :package_type) }

  it "does not allow two dependencies with the same asset identity" do
    asset = create(:asset)
    create(:dependency, asset: asset, name: "log4j-core", version: "2.14.1", package_type: "java-archive")
    duplicate = build(:dependency, asset: asset, name: "log4j-core", version: "2.14.1", package_type: "java-archive")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:asset_id]).to include("has already been taken")
  end
end
