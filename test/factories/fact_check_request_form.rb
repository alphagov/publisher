FactoryBot.define do
  factory :fact_check_request_form do
    skip_create

    association :edition, :draft
    association :user, :govuk_editor
    email_addresses { "stub@email.com" }
    deadline_1i { 5.days.from_now.to_date.year }
    deadline_2i { 5.days.from_now.to_date.month }
    deadline_3i { 5.days.from_now.to_date.day }
    reason_for_change { "because" }
    zendesk_number { 1_234_567 }
  end
end
