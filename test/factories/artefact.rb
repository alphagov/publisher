FactoryBot.define do
  factory :artefact do
    sequence(:name) { |n| "Artefact #{n}" }
    sequence(:slug) { |n| "slug-#{n}" }
    kind { Artefact::FORMATS.first }
    owning_app { "publisher" }
    content_id { SecureRandom.uuid }
    language { "en" }

    trait :with_published_edition do
      after(:create) do |object|
        create("#{object.kind}_edition".to_sym, panopticon_id: object.id, slug: object.slug, state: "published")
      end
    end

    trait :non_publisher do
      kind { "smart-answer" }
      owning_app { "smartanswers" }
    end

    trait :draft do
      state { "draft" }
    end

    trait :live do
      state { "live" }
    end

    trait :archived do
      state { "archived" }
    end

    factory :draft_artefact, traits: [:draft]
    factory :live_artefact, traits: [:live]
    factory :archived_artefact, traits: [:archived]
    factory :live_artefact_with_edition, traits: %i[live with_published_edition]
    factory :non_publisher_artefact, traits: [:non_publisher]
  end
end
