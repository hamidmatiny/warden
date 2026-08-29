FactoryBot.define do
  factory :asset_call do
    association :caller, factory: :asset
    association :callee, factory: :asset
  end
end
