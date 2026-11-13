require "test_helper"

class OrganisationsTest < ActiveSupport::TestCase
  setup do
    stub_linkables
  end

  test "returns sorted organisations" do
    assert_equal(
      [{ title: "Department for Education", acronym: "DfE", state: "published", content_id: "ebd15ade-73b2-4eaf-b1c3-43034a42eb37" },
       { title: "Student Loans Company", acronym: "SLC", state: "published", content_id: "9a9111aa-1db8-4025-8dd2-e08ec3175e72" },
       { title: "Test Org 3 No Acronym", acronym: "", state: "published", content_id: "87fb8d96-cd9f-4de2-839c-e7ae0381856a" },
       { title: "Test Org 4 No Acronym in Draft", acronym: "", state: "draft", content_id: "72a7eb6c-93bf-4c33-813e-3c89d22e80bb" },
       { title: "Test Org 5 Acronym in Draft", acronym: "ORG5", state: "draft", content_id: "432906aa-751e-4618-b938-d8321a155527" }],
      Tagging::Organisations.new.organisations,
    )
  end
end
