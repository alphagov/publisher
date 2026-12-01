FactoryBot.define do
  trait :scheduled_for_publishing do
    state { "scheduled_for_publishing" }
    publish_at { 1.day.from_now }
  end

  trait :published do
    state { "published" }
  end

  trait :ready do
    state { "ready" }
  end

  trait :fact_check do
    state { "fact_check" }
  end

  trait :fact_check_received do
    state { "fact_check_received" }
  end

  trait :in_review do
    state { "in_review" }
    review_requested_at { Time.zone.now }
  end

  trait :draft do
    state { "draft" }
  end

  trait :archived do
    state { "archived" }
  end

  trait :amends_needed do
    state { "amends_needed" }
  end

  trait :with_link_check_report do
    transient do
      batch_id { 1 }
      link_uris { [] }
    end

    link_check_reports do
      [build(
        :link_check_report,
        :with_links,
        batch_id:,
        link_uris:,
      )]
    end
  end

  factory :edition do
    transient do
      body { "Some body text" }
    end

    editionable do
      build(:create_answer, body:)
    end

    sequence(:version_number)

    panopticon_id do
      a = create(:artefact, kind: kind_for_artefact)
      a.id
    end

    sequence(:slug) { |n| "slug-#{n}" }
    sequence(:title) { |n| "A key answer to your question #{n}" }

    after :build do |ed, evaluator|
      if !evaluator.version_number.nil?
        ed.version_number = evaluator.version_number
      elsif (previous = ed.series.order(version_number: "desc").first)
        ed.version_number = previous.version_number + 1
      end
    end

    trait :auth_bypass_id do
      auth_bypass_id { SecureRandom.uuid }
    end

    trait :welsh do
      panopticon_id { create(:artefact, language: "cy", kind: kind_for_artefact).id }
    end

    trait :scheduled_for_publishing do
      state { "scheduled_for_publishing" }
      publish_at { 1.day.from_now }
    end

    trait :published do
      state { "published" }
    end

    trait :ready do
      state { "ready" }
    end

    trait :fact_check do
      transient do
        requester { create(:user, :govuk_editor) }
        sent_out_at { Time.zone.now }
        customised_message { "Example customised message" }
      end

      state { "fact_check" }
      actions { [build(:action, request_type: Action::SEND_FACT_CHECK, customised_message:, requester:, created_at: sent_out_at)] }
    end

    # Sent through fact-check-manager, which does not record a customised message.
    trait :fact_check_via_manager do
      fact_check
      customised_message { nil }
    end

    trait :fact_check_received do
      transient do
        received_at { Time.zone.now }
      end

      state { "fact_check_received" }
      actions { [build(:action, request_type: Action::RECEIVE_FACT_CHECK, created_at: received_at)] }
    end

    trait :in_review do
      transient do
        requester { create(:user, :govuk_editor) }
      end

      state { "in_review" }
      actions { [build(:action, request_type: Action::REQUEST_REVIEW, requester:)] }
      review_requested_at { Time.zone.now }
    end

    trait :draft do
      state { "draft" }
    end

    trait :with_body do
      body { "Some body text" }
    end

    trait :is_major_change do
      major_change { true }
      change_note { "Default major change note" }
    end

    trait :with_previous_published_edition do
      after :build do |edition|
        previous_edition = create(:edition, :published)

        edition.panopticon_id = previous_edition.panopticon_id
        edition.body = "Some updated body"
      end
    end
  end
end
