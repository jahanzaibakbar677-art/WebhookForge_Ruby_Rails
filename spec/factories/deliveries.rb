FactoryBot.define do
  factory :delivery do
    event
    endpoint
    status { :pending }
  end
end
