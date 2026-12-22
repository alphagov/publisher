require "integration_test_helper"
require "support/ga4_test_helpers"

class Ga4TrackingEditTest < JavascriptIntegrationTest
  include Ga4TestHelpers

  setup do
    setup_users

    @edition = FactoryBot.create(:answer_edition, title: "Answer edition")
    @guide_edition = FactoryBot.create(:guide_edition_with_two_parts, title: "Guide edition")
    @assigned_edition = FactoryBot.create(:edition, assigned_to: @author, created_at: 5.days.ago)
    @in_review_edition = FactoryBot.create(:edition, :in_review, reviewer: @reviewer, created_at: 6.days.ago)

    @assigned_edition.actions.create! request_type: Action::ASSIGN, requester_id: @author.id, created_at: 4.days.ago
    @in_review_edition.actions.create! request_type: Action::REQUEST_REVIEW, requester_id: @author.id, created_at: 4.days.ago
  end

  context "Edit page" do
    setup do
      visit edition_path(@edition)
    end

    should "push the correct values to the dataLayer when events are triggered" do
      disable_form_submit

      fill_in "Title", with: "The title"
      fill_in "Meta tag description", with: "the-meta-tag-description"
      fill_in "Body", with: "The body text"
      find("label", text: "Yes").click
      find("label", text: "No").click
      click_button "Save"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Title", event_data[0]["section"]
      assert_equal "9", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "4", event_data[0]["index"]["index_section_count"]

      assert_equal "select", event_data[1]["action"]
      assert_equal "select_content", event_data[1]["event_name"]
      assert_equal "Meta tag description", event_data[1]["section"]
      assert_equal "24", event_data[1]["text"]
      assert_equal "2", event_data[1]["index"]["index_section"]
      assert_equal "4", event_data[1]["index"]["index_section_count"]

      assert_equal "select", event_data[2]["action"]
      assert_equal "select_content", event_data[2]["event_name"]
      assert_equal "Body", event_data[2]["section"]
      assert_equal "13", event_data[2]["text"]
      assert_equal "3", event_data[2]["index"]["index_section"]
      assert_equal "4", event_data[2]["index"]["index_section_count"]

      assert_equal "select", event_data[3]["action"]
      assert_equal "select_content", event_data[3]["event_name"]
      assert_equal "Is this beta content?", event_data[3]["section"]
      assert_equal "Yes", event_data[3]["text"]
      assert_equal "4", event_data[3]["index"]["index_section"]
      assert_equal "4", event_data[3]["index"]["index_section_count"]

      assert_equal "select", event_data[4]["action"]
      assert_equal "select_content", event_data[4]["event_name"]
      assert_equal "Is this beta content?", event_data[4]["section"]
      assert_equal "No", event_data[4]["text"]
      assert_equal "4", event_data[4]["index"]["index_section"]
      assert_equal "4", event_data[4]["index"]["index_section_count"]

      assert_equal "Save", event_data[5]["action"]
      assert_equal "form_response", event_data[5]["event_name"]
      assert_equal "Edit - Answer edition", event_data[5]["section"]
      assert_equal "{\"Title\":\"9\",\"Meta tag description\":\"24\",\"Body\":\"13\",\"Is this beta content?\":\"No\"}", event_data[5]["text"]
      assert_equal "Answer", event_data[5]["tool_name"]
      assert_equal "edit", event_data[5]["type"]
    end

    should "push the correct values to the dataLayer when a form error is triggered" do
      fill_in "Title", with: ""
      click_button "Save"

      assert page.has_css?(".gem-c-error-summary")

      event_data = get_event_data

      assert_equal "error", event_data[0]["action"]
      assert_equal "form_error", event_data[0]["event_name"]
      assert_equal "Edit edition", event_data[0]["type"]
      assert_equal "Enter a title", event_data[0]["text"]
      assert_equal "Title", event_data[0]["section"]
      assert_equal "Answer", event_data[0]["tool_name"]
    end
  end

  context "Edit page of edition in 'scheduled' state" do
    setup do
      @edition.state = "scheduled_for_publishing"
      @edition.publish_at = Time.zone.now + 1.day
      @edition.save!
      visit edition_path(@edition)
      disable_links
    end

    should "push the correct values to the dataLayer when the 'Option' links are clicked" do
      within ".sidebar-components" do
        click_link "Cancel scheduling"
        click_link "Publish now"
      end

      event_data = get_event_data

      assert_equal "navigation", event_data[0]["event_name"]
      assert_equal "generic_link", event_data[0]["type"]
      assert_equal "/editions/#{@edition.id}/cancel_scheduled_publishing_page", event_data[0]["url"]
      assert_equal "Cancel scheduling", event_data[0]["text"]
      assert_equal "false", event_data[0]["external"]
      assert_equal current_host, event_data[0]["link_domain"]
      assert_equal "primary click", event_data[0]["method"]

      assert_equal "navigation", event_data[1]["event_name"]
      assert_equal "generic_link", event_data[1]["type"]
      assert_equal "/editions/#{@edition.id}/send_to_publish_page", event_data[1]["url"]
      assert_equal "Publish now", event_data[1]["text"]
      assert_equal "false", event_data[1]["external"]
      assert_equal current_host, event_data[1]["link_domain"]
      assert_equal "primary click", event_data[1]["method"]
    end
  end

  context "Edit page of a Guide edition" do
    setup do
      visit edition_path(@guide_edition)
      disable_links
      disable_form_submit
    end

    should "push the correct values to the dataLayer when Guide edition accordion controls are clicked" do
      click_button "Show all sections"
      within all(".govuk-accordion__section-header")[0] do
        click_button "Hide"
        click_button "Show"
      end
      within all(".govuk-accordion__section-content")[0] do
        click_link "Delete chapter"
      end
      within all(".govuk-accordion__section-header")[1] do
        click_button "Hide"
        click_button "Show"
      end
      within all(".govuk-accordion__section-content")[1] do
        click_link "Delete chapter"
      end
      click_link "Add a new chapter"
      click_button "Hide all sections"
      click_button "Save"

      event_data = get_event_data

      # click_button "Show all sections"
      assert_equal "opened", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "accordion", event_data[0]["type"]
      assert_equal "Show all sections", event_data[0]["text"]
      assert_equal "0", event_data[0]["index"]["index_section"]
      assert_equal "2", event_data[0]["index"]["index_section_count"]

      # click_button "Hide"
      assert_equal "closed", event_data[1]["action"]
      assert_equal "select_content", event_data[1]["event_name"]
      assert_equal "accordion", event_data[1]["type"]
      assert_equal @guide_edition.parts[0].title, event_data[1]["text"]
      assert_equal "1", event_data[1]["index"]["index_section"]
      assert_equal "2", event_data[1]["index"]["index_section_count"]

      # click_button "Show"
      assert_equal "opened", event_data[2]["action"]
      assert_equal "select_content", event_data[2]["event_name"]
      assert_equal "accordion", event_data[2]["type"]
      assert_equal @guide_edition.parts[0].title, event_data[2]["text"]
      assert_equal "1", event_data[2]["index"]["index_section"]
      assert_equal "2", event_data[2]["index"]["index_section_count"]

      # click_link "Delete chapter"
      assert_equal "navigation", event_data[3]["event_name"]
      assert_equal "accordion", event_data[3]["type"]
      assert_equal "Delete chapter", event_data[3]["text"]
      assert_equal "2", event_data[3]["index"]["index_link"]
      assert_equal "1", event_data[3]["index"]["index_section"]
      assert_equal "2", event_data[3]["index"]["index_section_count"]
      assert_equal current_host, event_data[3]["link_domain"]
      assert_equal "/editions/#{@guide_edition.id}/guide_parts/#{@guide_edition.parts[0].id}/confirm_destroy", event_data[3]["url"]

      # click_button "Hide"
      assert_equal "closed", event_data[4]["action"]
      assert_equal "select_content", event_data[4]["event_name"]
      assert_equal "accordion", event_data[4]["type"]
      assert_equal @guide_edition.parts[1].title, event_data[4]["text"]
      assert_equal "2", event_data[4]["index"]["index_section"]
      assert_equal "2", event_data[4]["index"]["index_section_count"]

      # click_button "Show"
      assert_equal "opened", event_data[5]["action"]
      assert_equal "select_content", event_data[5]["event_name"]
      assert_equal "accordion", event_data[5]["type"]
      assert_equal @guide_edition.parts[1].title, event_data[5]["text"]
      assert_equal "2", event_data[5]["index"]["index_section"]
      assert_equal "2", event_data[5]["index"]["index_section_count"]

      # click_link "Delete chapter"
      assert_equal "navigation", event_data[6]["event_name"]
      assert_equal "accordion", event_data[6]["type"]
      assert_equal "Delete chapter", event_data[6]["text"]
      assert_equal "2", event_data[6]["index"]["index_link"]
      assert_equal "2", event_data[6]["index"]["index_section"]
      assert_equal "2", event_data[6]["index"]["index_section_count"]
      assert_equal current_host, event_data[6]["link_domain"]
      assert_equal "/editions/#{@guide_edition.id}/guide_parts/#{@guide_edition.parts[1].id}/confirm_destroy", event_data[6]["url"]

      # click_link "Add a new chapter"
      assert_equal "navigation", event_data[7]["event_name"]
      assert_equal "accordion", event_data[7]["type"]
      assert_equal "Add a new chapter", event_data[7]["text"]
      assert_equal "1", event_data[7]["index"]["index_link"]
      assert_equal "1", event_data[7]["index"]["index_section"]
      assert_equal "1", event_data[7]["index"]["index_section_count"]
      assert_equal current_host, event_data[7]["link_domain"]
      assert_equal "/editions/#{@guide_edition.id}/guide_parts/new", event_data[7]["url"]

      # click_button "Hide all sections"
      assert_equal "closed", event_data[8]["action"]
      assert_equal "select_content", event_data[8]["event_name"]
      assert_equal "accordion", event_data[8]["type"]
      assert_equal "Hide all sections", event_data[8]["text"]
      assert_equal "0", event_data[8]["index"]["index_section"]
      assert_equal "2", event_data[8]["index"]["index_section_count"]

      # click_button "Save"
      assert_equal "Save", event_data[9]["action"]
      assert_equal "form_response", event_data[9]["event_name"]
      assert_equal "Edit - Guide edition", event_data[9]["section"]
      assert_equal "{\"Title\":\"13,6,7\",\"Slug\":\"8,8\",\"Body\":\"26,31\",\"Is every chapter part of a step by step?\":\"No\",\"Is this beta content?\":\"No\"}", event_data[9]["text"]
      assert_equal "Guide", event_data[9]["tool_name"]
      assert_equal "edit", event_data[9]["type"]
    end
  end

  context "Guide edition in 'ready' state" do
    setup do
      @guide_edition.state = "ready"
      @guide_edition.save!
      visit edition_path(@guide_edition)
      disable_links
      disable_form_submit
    end

    should "push the correct values to the dataLayer when the 'Option' links are clicked" do
      within ".sidebar-components" do
        click_link "Reorder chapters"
        click_link "Fact check"
        click_link "Schedule"
        click_link "Publish"
      end

      event_data = get_event_data

      assert_equal "navigation", event_data[0]["event_name"]
      assert_equal "generic_link", event_data[0]["type"]
      assert_equal "/editions/#{@guide_edition.id}/guide_parts/reorder", event_data[0]["url"]
      assert_equal "Reorder chapters", event_data[0]["text"]
      assert_equal "false", event_data[0]["external"]
      assert_equal current_host, event_data[0]["link_domain"]
      assert_equal "primary click", event_data[0]["method"]

      assert_equal "navigation", event_data[1]["event_name"]
      assert_equal "generic_link", event_data[1]["type"]
      assert_equal "/editions/#{@guide_edition.id}/send_to_fact_check_page", event_data[1]["url"]
      assert_equal "Fact check", event_data[1]["text"]
      assert_equal "false", event_data[1]["external"]
      assert_equal current_host, event_data[1]["link_domain"]
      assert_equal "primary click", event_data[1]["method"]

      assert_equal "navigation", event_data[2]["event_name"]
      assert_equal "generic_link", event_data[2]["type"]
      assert_equal "/editions/#{@guide_edition.id}/schedule_page", event_data[2]["url"]
      assert_equal "Schedule", event_data[2]["text"]
      assert_equal "false", event_data[2]["external"]
      assert_equal current_host, event_data[2]["link_domain"]
      assert_equal "primary click", event_data[2]["method"]

      assert_equal "navigation", event_data[3]["event_name"]
      assert_equal "generic_link", event_data[3]["type"]
      assert_equal "/editions/#{@guide_edition.id}/send_to_publish_page", event_data[3]["url"]
      assert_equal "Publish", event_data[3]["text"]
      assert_equal "false", event_data[3]["external"]
      assert_equal current_host, event_data[3]["link_domain"]
      assert_equal "primary click", event_data[3]["method"]
    end
  end

  context "Edit a guide page" do
    setup do
      visit edition_path(@guide_edition)
      click_on "Add a new chapter"
    end

    should "push the correct values to the dataLayer when a form error is triggered on a Guide part page" do
      login_as_govuk_editor
      fill_in "Title", with: ""
      fill_in "Slug", with: ""
      click_button "Save"

      assert page.has_css?(".gem-c-error-summary")

      event_data = get_event_data

      assert_equal "error", event_data[0]["action"]
      assert_equal "form_error", event_data[0]["event_name"]
      assert_equal "Edit edition", event_data[0]["type"]
      assert_equal "Enter a title", event_data[0]["text"]
      assert_equal "Title", event_data[0]["section"]
      assert_equal "Guide", event_data[0]["tool_name"]

      assert_equal "error", event_data[1]["action"]
      assert_equal "form_error", event_data[1]["event_name"]
      assert_equal "Edit edition", event_data[1]["type"]
      assert_equal "Enter a slug", event_data[1]["text"]
      assert_equal "Slug", event_data[1]["section"]
      assert_equal "Guide", event_data[1]["tool_name"]
    end
  end

  context "Edit assignee page" do
    setup do
      visit edit_assignee_edition_path(@assigned_edition)
      disable_form_submit
    end

    should "push the correct values to the dataLayer when users are assigned to an edition" do
      find(".gem-c-select-with-search").click
      find(".choices__list--dropdown .choices__list div", exact_text: "None").click
      click_button "Save"
      find(".gem-c-select-with-search").click
      find(".choices__list--dropdown .choices__list div", exact_text: "Author").click
      click_button "Save"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Assign to", event_data[0]["section"]
      assert_equal "None", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - Assign person", event_data[1]["section"]
      assert_equal "{\"Assign to\":\"None\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]

      assert_equal "select", event_data[2]["action"]
      assert_equal "select_content", event_data[2]["event_name"]
      assert_equal "Assign to", event_data[2]["section"]
      assert_equal "[REDACTED]", event_data[2]["text"]
      assert_equal "1", event_data[2]["index"]["index_section"]
      assert_equal "1", event_data[2]["index"]["index_section_count"]

      assert_equal "Save", event_data[3]["action"]
      assert_equal "form_response", event_data[3]["event_name"]
      assert_equal "Edit - Assign person", event_data[3]["section"]
      assert_equal "{\"Assign to\":\"[REDACTED]\"}", event_data[3]["text"]
      assert_equal "Answer", event_data[3]["tool_name"]
      assert_equal "edit", event_data[3]["type"]
    end
  end

  context "Assign 2i reviewer page" do
    setup do
      visit edit_reviewer_edition_path(@in_review_edition)
      disable_form_submit
    end

    should "push the correct values to the dataLayer when users are assigned as a 2i reviewer" do
      find(".gem-c-select-with-search").click
      find(".choices__list--dropdown .choices__list div", exact_text: "None").click
      click_button "Save"
      find(".gem-c-select-with-search").click
      find(".choices__list--dropdown .choices__list div", exact_text: "Author").click
      click_button "Save"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Assign to", event_data[0]["section"]
      assert_equal "None", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - Assign 2i reviewer", event_data[1]["section"]
      assert_equal "{\"Assign to\":\"None\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]

      assert_equal "select", event_data[2]["action"]
      assert_equal "select_content", event_data[2]["event_name"]
      assert_equal "Assign to", event_data[2]["section"]
      assert_equal "[REDACTED]", event_data[2]["text"]
      assert_equal "1", event_data[2]["index"]["index_section"]
      assert_equal "1", event_data[2]["index"]["index_section_count"]

      assert_equal "Save", event_data[3]["action"]
      assert_equal "form_response", event_data[3]["event_name"]
      assert_equal "Edit - Assign 2i reviewer", event_data[3]["section"]
      assert_equal "{\"Assign to\":\"[REDACTED]\"}", event_data[3]["text"]
      assert_equal "Answer", event_data[3]["tool_name"]
      assert_equal "edit", event_data[3]["type"]
    end
  end

  context "Send to 2i page" do
    setup do
      visit send_to_2i_page_edition_path(@edition)
      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Comment (optional)", with: "Some comment"
      click_button "Send to 2i"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Comment (optional)", event_data[0]["section"]
      assert_equal "12", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - Send to 2i", event_data[1]["section"]
      assert_equal "{\"Comment (optional)\":\"12\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]
    end
  end

  context "Skip review page" do
    setup do
      login_as(@other)

      visit skip_review_page_edition_path(@edition)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Comment (optional)", with: "Comment on skipping review"
      click_button "Skip review"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Comment (optional)", event_data[0]["section"]
      assert_equal "26", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - Skip review", event_data[1]["section"]
      assert_equal "{\"Comment (optional)\":\"26\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]
    end
  end

  context "Request amendments page" do
    setup do
      visit request_amendments_page_edition_path(@edition.id)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Amendment details (optional)", with: "Some amendment details"
      click_button "Request amendments"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Amendment details (optional)", event_data[0]["section"]
      assert_equal "22", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - Request amendments", event_data[1]["section"]
      assert_equal "{\"Amendment details (optional)\":\"22\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]
    end
  end

  context "No changes needed page" do
    setup do
      visit no_changes_needed_page_edition_path(@edition.id)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Comment (optional)", with: "Some comment or other"
      click_button "Approve 2i"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Comment (optional)", event_data[0]["section"]
      assert_equal "21", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - No changes needed", event_data[1]["section"]
      assert_equal "{\"Comment (optional)\":\"21\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]
    end
  end

  context "Send to fact check page (without Fact check manager api)" do
    setup do
      stub_holidays_used_by_fact_check
      @edition.state = "ready"
      @edition.save!

      visit send_to_fact_check_page_edition_path(@edition.id)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Email addresses", with: "fact-checker-one@example.com"
      fill_in "Customised message", with: "Some message"
      click_button "Send for fact check"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Email addresses", event_data[0]["section"]
      assert_equal "28", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "2", event_data[0]["index"]["index_section_count"]

      assert_equal "select", event_data[1]["action"]
      assert_equal "select_content", event_data[1]["event_name"]
      assert_equal "Customised message", event_data[1]["section"]
      assert_equal "12", event_data[1]["text"]
      assert_equal "2", event_data[1]["index"]["index_section"]
      assert_equal "2", event_data[1]["index"]["index_section_count"]

      assert_equal "Save", event_data[2]["action"]
      assert_equal "form_response", event_data[2]["event_name"]
      assert_equal "Edit - Send to fact check", event_data[2]["section"]
      assert_equal "{\"Email addresses\":\"28\",\"Customised message\":\"12\"}", event_data[2]["text"]
      assert_equal "Answer", event_data[2]["tool_name"]
      assert_equal "edit", event_data[2]["type"]
    end
  end

  context "Send to fact check page (with Fact check manager api)" do
    setup do
      today = Date.parse("2025-10-29")
      @test_strategy.switch!(:fact_check_manager_api, true)
      stub_holidays_used_by_fact_check
      @edition.state = "ready"
      @edition.save!

      Timecop.freeze(today) do
        visit send_to_fact_check_page_edition_path(@edition.id)
      end
    end

    should "push the correct values to the dataLayer when user interacts with the form" do
      disable_form_submit
      disable_links

      fill_in "Email addresses", with: "fact-checker-one@example.com"
      fill_in "Reason for change (optional)", with: "Some reason"
      fill_in "Zendesk ticket number (optional)", with: "1234567"
      fill_in "Day", with: "1"
      fill_in "Month", with: "11"
      fill_in "Year", with: "2025"
      click_link "Cancel"
      click_button "Continue"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "4", event_data[0]["index"]["index_section_count"]
      assert_equal "Email addresses", event_data[0]["section"]
      assert_equal "28", event_data[0]["text"]

      assert_equal "select", event_data[1]["action"]
      assert_equal "select_content", event_data[1]["event_name"]
      assert_equal "2", event_data[1]["index"]["index_section"]
      assert_equal "4", event_data[1]["index"]["index_section_count"]
      assert_equal "Reason for change (optional)", event_data[1]["section"]
      assert_equal "11", event_data[1]["text"]

      assert_equal "select", event_data[2]["action"]
      assert_equal "select_content", event_data[2]["event_name"]
      assert_equal "3", event_data[2]["index"]["index_section"]
      assert_equal "4", event_data[2]["index"]["index_section_count"]
      assert_equal "Zendesk ticket number (optional)", event_data[2]["section"]
      assert_equal "7", event_data[2]["text"]

      assert_equal "select", event_data[3]["action"]
      assert_equal "select_content", event_data[3]["event_name"]
      assert_equal "4", event_data[3]["index"]["index_section"]
      assert_equal "4", event_data[3]["index"]["index_section_count"]
      assert_equal "Deadline", event_data[3]["section"]
      assert_equal "1/11/2025", event_data[3]["text"]

      assert_equal "navigation", event_data[4]["event_name"]
      assert_equal "false", event_data[4]["external"]
      assert_equal "Cancel", event_data[4]["text"]
      assert_equal current_host, event_data[4]["link_domain"]
      assert_equal "primary click", event_data[4]["method"]
      assert_equal "generic_link", event_data[4]["type"]
      assert_equal "/editions/#{@edition.id}", event_data[4]["url"]

      assert_equal "Save", event_data[5]["action"]
      assert_equal "form_response", event_data[5]["event_name"]
      assert_equal "Edit - Send to fact check", event_data[5]["section"]
      assert_equal "{\"Email addresses\":\"28\",\"Reason for change (optional)\":\"11\",\"Zendesk ticket number (optional)\":\"7\",\"Deadline - Day\":\"1\",\"Deadline - Month\":\"11\",\"Deadline - Year\":\"2025\"}", event_data[5]["text"]
      assert_equal "Answer", event_data[5]["tool_name"]
      assert_equal "edit", event_data[5]["type"]
    end

    should "push the correct form_error values to the dataLayer when user enters blank/non-digit/blank values" do
      fill_in "Email addresses", with: ""
      fill_in "Zendesk ticket number (optional)", with: "abcdefg"
      fill_in "Day", with: ""
      fill_in "Month", with: ""
      fill_in "Year", with: ""
      click_button "Continue"

      assert page.has_css?("h2", text: "There is a problem")

      event_data = get_event_data

      assert_equal "error", event_data[0]["action"]
      assert_equal "form_error", event_data[0]["event_name"]
      assert_equal "Email addresses", event_data[0]["section"]
      assert_equal "Enter one or more email addresses", event_data[0]["text"]
      assert_equal "Answer", event_data[0]["tool_name"]
      assert_equal "Edit edition", event_data[0]["type"]

      assert_equal "error", event_data[1]["action"]
      assert_equal "form_error", event_data[1]["event_name"]
      assert_equal "Zendesk number", event_data[1]["section"]
      assert_equal "Zendesk ticket number must be at least 7 digits long", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "Edit edition", event_data[1]["type"]

      assert_equal "error", event_data[2]["action"]
      assert_equal "form_error", event_data[2]["event_name"]
      assert_equal "Deadline", event_data[2]["section"]
      assert_equal "Enter a deadline", event_data[2]["text"]
      assert_equal "Answer", event_data[2]["tool_name"]
      assert_equal "Edit edition", event_data[2]["type"]
    end

    should "push the correct form_error values to the dataLayer when user enters invalid/short/out-of-range values" do
      fill_in "Email addresses", with: "invalid.email.address"
      fill_in "Zendesk ticket number (optional)", with: "123456"
      fill_in "Day", with: "28"
      fill_in "Month", with: "9"
      fill_in "Year", with: "2024"
      click_button "Continue"

      assert page.has_css?("h2", text: "There is a problem")

      event_data = get_event_data

      assert_equal "error", event_data[0]["action"]
      assert_equal "form_error", event_data[0]["event_name"]
      assert_equal "Zendesk number", event_data[0]["section"]
      assert_equal "Zendesk ticket number must be at least 7 digits long", event_data[0]["text"]
      assert_equal "Answer", event_data[0]["tool_name"]
      assert_equal "Edit edition", event_data[0]["type"]

      assert_equal "error", event_data[1]["action"]
      assert_equal "form_error", event_data[1]["event_name"]
      assert_equal "Email addresses", event_data[1]["section"]
      assert_equal "Email addresses are invalid", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "Edit edition", event_data[1]["type"]

      assert_equal "error", event_data[2]["action"]
      assert_equal "form_error", event_data[2]["event_name"]
      assert_equal "Deadline", event_data[2]["section"]
      assert_equal "The date must be today or up to 30 days in the future", event_data[2]["text"]
      assert_equal "Answer", event_data[2]["tool_name"]
      assert_equal "Edit edition", event_data[2]["type"]
    end

    should "push the correct values to the dataLayer on Page 2 form submission and go back" do
      skip "Disabled pending GA4 event change investigation due to linkified button"
      today = Date.parse("2025-10-29")

      Timecop.freeze(today) do
        fill_in "Email addresses", with: "fact-checker-one@example.com"
        click_button "Continue"

        assert page.has_button?("Confirm and send for fact check")

        disable_form_submit
        disable_links

        click_link "Back"
        click_button "Confirm and send for fact check"

        event_data = get_event_data

        # Page 2 "Back" link navigation event
        assert_equal "navigation", event_data[0]["event_name"]
        assert_equal "back", event_data[0]["type"]
        assert_equal "Back", event_data[0]["text"]
        assert_equal "false", event_data[0]["external"]
        assert_equal current_host, event_data[0]["link_domain"]
        assert_equal "primary click", event_data[0]["method"]
        assert event_data[0]["url"].start_with?("/editions/#{@edition.id}/send_to_fact_check_page")

        # Page 2 final submit form response event
        assert_equal "Save", event_data[1]["action"]
        assert_equal "form_response", event_data[1]["event_name"]
        assert_equal "Edit - Check email and send for fact check", event_data[1]["section"]
        assert_equal "{}", event_data[1]["text"]
        assert_equal "Answer", event_data[1]["tool_name"]
        assert_equal "edit", event_data[1]["type"]
      end
    end
  end

  context "Resend fact check email page" do
    setup do
      stub_holidays_used_by_fact_check
      @edition.state = "fact_check"
      @edition.save!

      FactoryBot.create(
        :action,
        requester: @govuk_requester,
        request_type: Action::SEND_FACT_CHECK,
        edition: @edition,
        email_addresses: "fact-checker-one@example.com, fact-checker-two@example.com",
        customised_message: "The customised message",
      )

      visit resend_fact_check_email_page_edition_path(@edition.id)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      click_button "Resend fact check email"

      event_data = get_event_data

      assert_equal "Save", event_data[0]["action"]
      assert_equal "form_response", event_data[0]["event_name"]
      assert_equal "Edit - Resend fact check email", event_data[0]["section"]
      assert_equal "{}", event_data[0]["text"]
      assert_equal "Answer", event_data[0]["tool_name"]
      assert_equal "edit", event_data[0]["type"]
    end
  end

  context "Schedule publication page" do
    setup do
      @edition.state = "ready"
      @edition.save!

      visit schedule_page_edition_path(@edition.id)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Comment (optional)", with: "A comment about scheduling"
      fill_in "Day", with: "1"
      fill_in "Month", with: "12"
      fill_in "Year", with: "2026"
      within :css, "select[name='publish_at_4i']" do
        select "09"
      end
      within :css, "select[name='publish_at_5i']" do
        select "02"
      end

      click_button "Schedule"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Comment (optional)", event_data[0]["section"]
      assert_equal "26", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "3", event_data[0]["index"]["index_section_count"]

      assert_equal "select", event_data[1]["action"]
      assert_equal "select_content", event_data[1]["event_name"]
      assert_equal "Publication date", event_data[1]["section"]
      assert_equal "1/12/2026", event_data[1]["text"]
      assert_equal "2", event_data[1]["index"]["index_section"]
      assert_equal "3", event_data[1]["index"]["index_section_count"]

      assert_equal "select", event_data[2]["action"]
      assert_equal "select_content", event_data[2]["event_name"]
      assert_equal "Publication time", event_data[2]["section"]
      assert_equal "09", event_data[2]["text"]
      assert_equal "3", event_data[2]["index"]["index_section"]
      assert_equal "3", event_data[2]["index"]["index_section_count"]

      assert_equal "select", event_data[3]["action"]
      assert_equal "select_content", event_data[3]["event_name"]
      assert_equal "Publication time", event_data[3]["section"]
      assert_equal "02", event_data[3]["text"]
      assert_equal "3", event_data[3]["index"]["index_section"]
      assert_equal "3", event_data[3]["index"]["index_section_count"]

      assert_equal "Save", event_data[4]["action"]
      assert_equal "form_response", event_data[4]["event_name"]
      assert_equal "Edit - Schedule publication", event_data[4]["section"]
      assert_equal "{\"Comment (optional)\":\"26\",\"Publication date - Day\":\"1\",\"Publication date - Month\":\"12\",\"Publication date - Year\":\"2026\",\"Publication time - Hour\":\"09\",\"Publication time - Minute\":\"02\"}", event_data[4]["text"]
      assert_equal "Answer", event_data[4]["tool_name"]
      assert_equal "edit", event_data[4]["type"]
    end
  end

  context "Cancel scheduled publication page" do
    setup do
      @edition.state = "scheduled_for_publishing"
      @edition.publish_at = Time.zone.now + 1.day
      @edition.save!

      visit cancel_scheduled_publishing_page_edition_path(@edition.id)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Comment (optional)", with: "A comment about cancelling the schedule"
      click_button "Cancel scheduled publishing"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Comment (optional)", event_data[0]["section"]
      assert_equal "39", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - Cancel scheduled publishing", event_data[1]["section"]
      assert_equal "{\"Comment (optional)\":\"39\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]
    end
  end

  context "Send to publish page" do
    setup do
      visit send_to_publish_page_edition_path(@edition.id)

      disable_form_submit
    end

    should "push the correct values to the dataLayer when events are triggered" do
      fill_in "Comment (optional)", with: "A comment about sending to publish"
      click_button "Send to publish"

      event_data = get_event_data

      assert_equal "select", event_data[0]["action"]
      assert_equal "select_content", event_data[0]["event_name"]
      assert_equal "Comment (optional)", event_data[0]["section"]
      assert_equal "34", event_data[0]["text"]
      assert_equal "1", event_data[0]["index"]["index_section"]
      assert_equal "1", event_data[0]["index"]["index_section_count"]

      assert_equal "Save", event_data[1]["action"]
      assert_equal "form_response", event_data[1]["event_name"]
      assert_equal "Edit - Send to publish", event_data[1]["section"]
      assert_equal "{\"Comment (optional)\":\"34\"}", event_data[1]["text"]
      assert_equal "Answer", event_data[1]["tool_name"]
      assert_equal "edit", event_data[1]["type"]
    end
  end
end
