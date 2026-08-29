FactoryBot.define do
  factory :dependency do
    asset
    sequence(:name) { |n| "package-#{n}" }
    version { "1.0.0" }
    package_type { "unknown" }
  end
end
