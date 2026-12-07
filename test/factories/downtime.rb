FactoryBot.define do
  factory :downtime do
    artefact
    message { "This service will be unavailable from 3pm to 6pm tomorrow" }
    start_time { Time.zone.tomorrow.in_time_zone.change(hour: 15) }
    end_time { Time.zone.tomorrow.in_time_zone.change(hour: 18) }
  end
end
