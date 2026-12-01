FactoryBot.define do
  factory :action do
    request_type { Action::IMPORTANT_NOTE }
    edition
    association :requester, factory: :user
    comment { "Default comment" }
  end
end
