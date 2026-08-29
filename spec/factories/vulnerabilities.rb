FactoryBot.define do
  factory :vulnerability do
    sequence(:cve_id) { |n| format("CVE-2024-%04d", n) }
    severity { "high" }
  end
end
