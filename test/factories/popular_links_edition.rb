FactoryBot.define do
  factory :popular_links, parent: :edition_base do
    title { "Homepage Popular Links" }
    auth_bypass_id { SecureRandom.uuid }

    transient do
      link_items do
        [
          { "url" => "/url1", "title" => "title1" },
          { "url" => "/url2", "title" => "title2" },
          { "url" => "/url3", "title" => "title3" },
          { "url" => "/url4", "title" => "title4" },
          { "url" => "/url5", "title" => "title5" },
          { "url" => "/url6", "title" => "title6" },
        ]
      end
    end

    editionable do
      build(:create_popular_links, link_items:)
    end

    panopticon_id { build(:artefact).id }
  end

  factory :create_popular_links, class: "PopularLinksEdition" do
  end
end
