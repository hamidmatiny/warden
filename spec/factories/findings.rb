FactoryBot.define do
  factory :finding do
    dependency
    vulnerability
    status { "open" }
  end
end
