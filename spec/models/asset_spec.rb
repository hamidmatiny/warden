require "rails_helper"

RSpec.describe Asset, type: :model do
  subject { create(:asset) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name) }
  it { is_expected.to validate_presence_of(:kind) }
  it { is_expected.to validate_inclusion_of(:kind).in_array(%w[repo service host]) }
  it { is_expected.to have_many(:dependencies).dependent(:destroy) }
  it { is_expected.to have_many(:outgoing_calls).class_name("AssetCall").with_foreign_key(:caller_id) }
  it { is_expected.to have_many(:incoming_calls).class_name("AssetCall").with_foreign_key(:callee_id) }
  it { is_expected.to have_many(:callees).through(:outgoing_calls) }
  it { is_expected.to have_many(:callers).through(:incoming_calls) }

  it "does not allow two assets with the same name" do
    create(:asset, name: "payments-api")
    duplicate = build(:asset, name: "payments-api")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:name]).to include("has already been taken")
  end

  it "rejects a kind outside the enum" do
    asset = build(:asset, kind: "widget")

    expect(asset).not_to be_valid
    expect(asset.errors[:kind]).to be_present
  end

  it "exposes callees and callers through asset calls" do
    caller = create(:asset, name: "edge")
    callee = create(:asset, name: "payments-api")
    create(:asset_call, caller: caller, callee: callee)

    expect(caller.callees).to contain_exactly(callee)
    expect(callee.callers).to contain_exactly(caller)
  end
end
