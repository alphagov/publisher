FactoryBot.define do
  factory :guide_edition, parent: :edition_base do
    title { "New Title" }

    transient do
      video_url { "some video url" }
    end

    editionable do
      video_url.eql?("some video url") ? build(:create_guide) : build(:create_guide, video_url:)
    end

    panopticon_id { create(:artefact, kind: "guide").id }
    state { "draft" }

    sequence(:version_number)
  end

  factory :create_guide, class: "GuideEdition" do
  end

  factory :guide_edition_with_two_parts, parent: :guide_edition do
    transient do
      mongo_ids { false }
    end

    after :build do |guide_edition, evaluator|
      [
        { title: "PART !", body: "This is some version text.", slug: "part-one", order: 1 },
        { title: "PART !!", body: "This is some more version text.", slug: "part-two", order: 2 },
      ].each.with_index(1) do |attributes, index|
        attributes[:mongo_id] = "MongoIsNoMore#{index}" if evaluator.mongo_ids
        guide_edition.parts.build(attributes)
      end
    end
  end

  factory :guide_edition_and_parts_have_mongo_ids, parent: :guide_edition_with_two_parts do
    mongo_ids { true }
  end

  factory :guide_edition_with_two_govspeak_parts, parent: :guide_edition do
    after :create do |getp|
      getp.parts.build(
        title: "Some Part Title!",
        body: "This is some **version** text.",
        slug: "part-one",
      )
      getp.parts.build(
        title: "Another Part Title",
        body: "This is [link](http://example.net/) text.",
        slug: "part-two",
      )
    end
  end
end
