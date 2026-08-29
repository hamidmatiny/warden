require "rails_helper"

RSpec.describe AssetCall, type: :model do
  subject { create(:asset_call) }

  it { is_expected.to belong_to(:caller).class_name("Asset") }
  it { is_expected.to belong_to(:callee).class_name("Asset") }
  it { is_expected.to validate_uniqueness_of(:caller_id).scoped_to(:callee_id) }

  it "does not allow two calls with the same caller and callee" do
    existing = create(:asset_call)
    duplicate = build(:asset_call, caller: existing.caller, callee: existing.callee)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:caller_id]).to include("has already been taken")
  end

  it "rejects a self-loop" do
    asset = create(:asset)
    call = build(:asset_call, caller: asset, callee: asset)

    expect(call).not_to be_valid
    expect(call.errors[:callee_id]).to include("cannot be the same as caller")
  end
end
