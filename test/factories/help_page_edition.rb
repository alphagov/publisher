FactoryBot.define do
  factory :help_page_edition, parent: :edition_base do
    title { "New Title" }

    transient do
      body { "Some body text" }
    end

    editionable do
      build(:create_help_page, body:)
    end

    panopticon_id { create(:artefact, kind: "help_page", slug:).id }

    sequence(:slug) { |n| "help/slug-#{n}" }
    sequence(:version_number)
  end

  factory :create_help_page, class: "HelpPageEdition" do
  end
end
