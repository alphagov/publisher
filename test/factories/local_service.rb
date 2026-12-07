FactoryBot.define do
  factory :local_service do
    sequence(:lgsl_code)
    providing_tier { %w[district unitary county] }
  end
end
