FactoryBot.define do
  factory :place_edition, class: "Edition" do
    title { "Far far away" }

    transient do
      introduction { "Test introduction" }
      more_information { "More information" }
      need_to_know { "This service is only available in England and Wales" }
      place_type { "Location location location" }
    end

    editionable do
      build(
        :create_place,
        introduction:,
        more_information:,
        need_to_know:,
        place_type:,
      )
    end

    panopticon_id { create(:artefact, kind: "place")&.id }

    sequence(:version_number)
  end

  factory :create_place, class: "PlaceEdition" do
  end
end
