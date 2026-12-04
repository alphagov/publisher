FactoryBot.define do
  factory :answer_edition, parent: :edition_base do
    title { "New Title" }

    transient do
      body { "some body" }
    end

    editionable do
      build(:create_answer, body:)
    end

    sequence(:version_number)

    panopticon_id { create(:artefact, kind: "answer").id }
  end

  factory :create_answer, class: "AnswerEdition" do
  end

  factory :answer_edition_with_link_check_report, traits: [:with_link_check_report], parent: :answer_edition do
  end
end
