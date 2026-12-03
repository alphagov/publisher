FactoryBot.define do
  factory :transaction_edition, parent: :edition_base do
    title { "New Title" }

    transient do
      introduction { "Test introduction" }
      more_information { "This is more information" }
      need_to_know { "This service is only available in England and Wales" }
      link { "http://continue.com" }
      will_continue_on { "To be continued..." }
      alternate_methods { "Method A or Method B" }
    end

    editionable do
      build(
        :create_transaction,
        introduction:,
        more_information:,
        need_to_know:,
        link:,
        will_continue_on:,
        alternate_methods:,
      )
    end

    panopticon_id { create(:artefact, kind: "transaction").id }

    sequence(:version_number)
  end

  factory :create_transaction, class: "TransactionEdition" do
  end
end
