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

  # A valid graph: a question whose only answer leads to an outcome
  factory :create_simple_smart_answer, class: "SimpleSmartAnswerEdition" do
    nodes do
      [
        build(:node, slug: "question-1", order: 1, options: [build(:option, label: "Yes", next_node: "outcome-2", order: 1)]),
        build(:node, :outcome, slug: "outcome-2", order: 2),
      ]
    end
  end

  factory :node, class: "SimpleSmartAnswerEdition::Node" do
    title { "New Title" }
    kind { "question" }
    sequence(:order)
    slug { "#{kind}-#{order}" }

    trait :outcome do
      kind { "outcome" }
    end
  end

  factory :option, class: "SimpleSmartAnswerEdition::Node::Option" do
  end
end
