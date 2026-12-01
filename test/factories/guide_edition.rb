FactoryBot.define do
  factory :guide_edition, class: "Edition" do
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

    trait :welsh do
      panopticon_id { create(:artefact, language: "cy", kind: kind_for_artefact).id }
    end
  end

  factory :create_guide, class: "GuideEdition" do
  end

  factory :guide_edition_with_two_parts, parent: :guide_edition do
    after :build do |guide_edition|
      guide_edition.parts.build(
        title: "PART !",
        body: "This is some version text.",
        slug: "part-one",
        order: 1,
      )
      guide_edition.parts.build(
        title: "PART !!",
        body: "This is some more version text.",
        slug: "part-two",
        order: 2,
      )
    end
  end

  factory :guide_edition_and_parts_have_mongo_ids, parent: :guide_edition do
    after :build do |guide_edition|
      guide_edition.parts.build(
        title: "PART !",
        body: "This is some version text.",
        slug: "part-one",
        order: 1,
        mongo_id: "MongoIsNoMore1",
      )
      guide_edition.parts.build(
        title: "PART !!",
        body: "This is some more version text.",
        slug: "part-two",
        order: 2,
        mongo_id: "MongoIsNoMore2",
      )
    end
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
