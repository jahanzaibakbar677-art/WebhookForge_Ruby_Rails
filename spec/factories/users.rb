FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "StrongPassw0rd!" }

    trait :admin do
      role { :admin }
    end
  end
end
