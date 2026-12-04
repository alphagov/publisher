FactoryBot.define do
  factory :link do
    uri { "https://www.gov.uk" }
    status { "ok" }
    checked_at { Time.zone.parse("2017-12-01").iso8601 }
    check_warnings { ["example check warnings"] }
    check_errors { ["example check errors"] }
    problem_summary { "example problem" }
    suggested_fix { "example fix" }
  end

  factory :link_check_report do
    batch_id { 1 }
    status { "in_progress" }
    edition
    links { [build(:link)] }

    trait :completed do
      status { "completed" }
      completed_at { Time.zone.now.iso8601 }
    end

    trait :with_links do
      transient do
        link_uris { [] }
        link_status { "pending" }
      end

      links do
        link_uris.map { |uri| build(:link, uri:, status: link_status) }
      end
    end
  end
end
