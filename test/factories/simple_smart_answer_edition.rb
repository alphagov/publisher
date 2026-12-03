FactoryBot.define do
  factory :simple_smart_answer_edition, parent: :edition_base do
    title { "Simple smart answer" }

    transient do
      body { "Introduction to the smart answer" }
    end

    editionable do
      build(:create_simple_smart_answer, body:)
    end

    panopticon_id { create(:artefact, kind: "simple_smart_answer")&.id }

    sequence(:version_number)
  end

  factory :create_simple_smart_answer, class: "SimpleSmartAnswerEdition" do
    nodes { build_list(:node, 2) }
  end

  factory :node, class: "SimpleSmartAnswerEdition::Node" do
    title { "New Title" }
    kind { "question" }
    sequence(:slug) { |n| "slug-#{n}" }
  end

  factory :option, class: "SimpleSmartAnswerEdition::Node::Option" do
  end
end
