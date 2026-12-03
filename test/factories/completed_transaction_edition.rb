FactoryBot.define do
  factory :completed_transaction_edition, parent: :edition_base do
    sequence(:slug) { |n| "done/slug-#{n}" }
    sequence(:version_number)

    title { "New Title" }

    transient do
      promotion_choice { "" }
      body { "Some body text" }
    end

    editionable do
      build(:create_completed_transaction, body:, promotion_choice:)
    end

    panopticon_id { create(:artefact, kind: "completed_transaction", slug:).id }
  end

  factory :create_completed_transaction, class: "CompletedTransactionEdition" do
  end
end
