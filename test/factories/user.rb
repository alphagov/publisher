FactoryBot.define do
  factory :user do
    sequence(:uid) { |n| "uid-#{n}" }
    sequence(:name) { |n| "Joe Bloggs #{n}" }
    sequence(:email) { |n| "joe#{n}@bloggs.com" }
    organisation_content_id { PublishService::GDS_ORGANISATION_ID }
    permissions { %w[signin] }

    trait :govuk_editor do
      permissions { %w[govuk_editor signin] }
    end

    trait :welsh_editor do
      permissions { %w[welsh_editor signin] }
    end

    trait :departmental_editor do
      permissions { %w[departmental_editor signin] }
    end

    trait :skip_review do
      permissions { %w[skip_review signin] }
    end

    trait :homepage_editor do
      permissions { %w[homepage_editor signin] }
    end

    trait :disabled do
      disabled { true }
    end
  end
end
