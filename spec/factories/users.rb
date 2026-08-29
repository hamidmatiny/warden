FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "op#{n}@example.com" }
    password { "password123" }
  end
end
