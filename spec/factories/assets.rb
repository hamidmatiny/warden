FactoryBot.define do
  factory :asset do
    sequence(:name) { |n| "asset-#{n}" }
    kind { "service" }
  end
end
