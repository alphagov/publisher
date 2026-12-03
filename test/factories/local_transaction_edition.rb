FactoryBot.define do
  factory :local_transaction_edition, parent: :edition_base do
    title { "New Title" }

    transient do
      cta_text { "Find your local council" }
      introduction { "Test introduction" }
      more_information { "This is more information" }
      need_to_know { "This service is only available in England and Wales" }
      before_results { "##before" }
      after_results { "##after" }
      scotland_availability { build(:scotland_availability) }
      wales_availability { build(:wales_availability) }
      northern_ireland_availability { build(:northern_ireland_availability) }
    end

    editionable do
      build(
        :create_local_transaction,
        lgil_code:,
        lgsl_code:,
        introduction:,
        cta_text:,
        more_information:,
        need_to_know:,
        before_results:,
        after_results:,
        scotland_availability:,
        wales_availability:,
        northern_ireland_availability:,
      )
    end

    panopticon_id { create(:artefact, kind: "local_transaction").id }

    lgsl_code { create(:local_service).lgsl_code }
    lgil_code { 1 }

    sequence(:version_number)
  end

  factory :create_local_transaction, class: "LocalTransactionEdition" do
  end

  factory :devolved_administration_availability, class: "DevolvedAdministrationAvailability" do
  end

  factory :scotland_availability, class: "ScotlandAvailability", parent: :devolved_administration_availability do
  end

  factory :wales_availability, class: "WalesAvailability", parent: :devolved_administration_availability do
  end

  factory :northern_ireland_availability, class: "NorthernIrelandAvailability", parent: :devolved_administration_availability do
  end
end
