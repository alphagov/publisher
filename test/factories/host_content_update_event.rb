FactoryBot.define do
  factory :host_content_update_event do
    skip_create

    author { build(:host_content_update_event_author) }
    created_at { Time.zone.now }
    content_id { SecureRandom.uuid }
    content_title { "Something" }
    document_type { "document_type" }

    initialize_with do
      new(
        author:,
        created_at:,
        content_id:,
        content_title:,
        document_type:,
      )
    end
  end

  factory :host_content_update_event_author, class: "HostContentUpdateEvent::Author" do
    skip_create

    name { "Someone" }
    email { "foo@example.com" }

    initialize_with do
      new(
        name:,
        email:,
      )
    end
  end
end
