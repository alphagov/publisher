class EditionsController < InheritedResources::Base
  include TabbedNavHelper
  layout "design_system"

  defaults resource_class: Edition, collection_name: "editions", instance_name: "resource"

  before_action :setup_view_paths, except: %i[index]
  before_action except: %i[index] do
    require_user_accessibility_to_edition(@resource)
  end
  before_action only: %i[unpublish confirm_unpublish process_unpublish] do
    require_govuk_editor(redirect_path: edition_path(resource))
  end
  before_action only: %i[skip_fact_check
                         admin
                         approve_fact_check
                         approve_fact_check_page
                         update
                         confirm_destroy
                         destroy
                         duplicate
                         edit_assignee
                         update_assignee
                         edit_reviewer
                         update_reviewer
                         request_amendments
                         request_amendments_page
                         no_changes_needed
                         no_changes_needed_page
                         send_to_2i
                         send_to_2i_page
                         send_to_publish
                         send_to_publish_page
                         cancel_scheduled_publishing
                         cancel_scheduled_publishing_page
                         schedule
                         schedule_page
                         send_to_fact_check
                         send_to_fact_check_page
                         send_to_fact_check_email_preview_page
                         resend_fact_check_email_page
                         resend_fact_check_email
                         add_edition_note
                         update_important_note
                         update_related_external_links] do
    require_editor_permissions
  end
  before_action only: %i[confirm_destroy destroy] do
    require_destroyable
  end
  before_action only: %i[skip_review skip_review_page] do
    require_skip_review_permission
  end
  before_action only: %i[edit_assignee update_assignee] do
    require_assignee_editable
  end
  before_action only: %i[edit_reviewer update_reviewer] do
    require_reviewer_editable
  end
  before_action only: %i[schedule_page] do
    require_schedulable
  end
  before_action only: %i[send_to_fact_check_page send_to_fact_check_email_preview_page send_to_fact_check] do
    require_can_send_fact_check
  end
  before_action only: %i[show admin metadata tagging history related_external_links unpublish] do
    @reviewer = User.where(name: @resource.reviewer).first if @resource.reviewer.present?
  end

  helper_method :locale_to_language

  SERVICE_REQUEST_ERROR_MESSAGE = "Due to a service problem, the request could not be made".freeze
  FACT_CHECK_SERVICE_REQUEST_ERROR_MESSAGE = "Due to a service problem, the fact check request could not be updated. The edition was successfully saved".freeze
  FACT_CHECK_RESEND_UNAVAILABLE_MESSAGE = "This fact check was not sent using Fact Check Manager. You cannot resend it; you'll need to send a new request".freeze

  def index
    redirect_to root_path
  end

  def show
    @artefact = @resource.artefact
    render action: "show"
  end

  alias_method :admin, :show
  alias_method :metadata, :show
  alias_method :unpublish, :show

  def tagging
    populate_tagging_form_values_from_publishing_api
    @linkables = Tagging::Linkables.new

    render action: "show"
  end

  def resend_fact_check_email_page
    render "secondary_nav_tabs/resend_fact_check_email_page"
  end

  def request_amendments_page
    render "secondary_nav_tabs/request_amendments_page"
  end

  def approve_fact_check_page
    render "secondary_nav_tabs/approve_fact_check_page"
  end

  def send_to_fact_check_page
    @form = FactCheckRequestForm.new(
      permitted_fact_check_request_form_params.merge(
        edition: @resource,
        user: current_user,
      ),
    )

    render "secondary_nav_tabs/send_to_fact_check_page"
  end

  def send_to_2i_page
    render "secondary_nav_tabs/send_to_2i_page"
  end

  def no_changes_needed_page
    render "secondary_nav_tabs/no_changes_needed_page"
  end

  def skip_review_page
    render "secondary_nav_tabs/skip_review_page"
  end

  def schedule_page
    render "secondary_nav_tabs/schedule_page"
  end

  def send_to_publish_page
    render "secondary_nav_tabs/send_to_publish_page"
  end

  def cancel_scheduled_publishing_page
    render "secondary_nav_tabs/cancel_scheduled_publishing_page"
  end

  def duplicate
    command = EditionDuplicator.new(@resource, current_user)
    target_edition_class_name = "#{params[:to]}_edition".classify if params[:to]

    if !@resource.can_create_new_edition?
      flash[:warning] = "Another person has created a newer edition"
      redirect_to edition_path(resource)
    elsif command.duplicate(target_edition_class_name, current_user)
      new_edition = command.new_edition
      UpdateWorker.perform_async(new_edition.id.to_s)
      flash[:success] = "New edition created"
      redirect_to edition_path(new_edition)
    else
      flash[:danger] = command.error_message
      redirect_to edition_path(resource)
    end
  rescue StandardError => e
    Rails.logger.error "Error #{e.class} #{e.message}"
    @resource.errors.add(:show, "Due to a service problem, the edition couldn't be duplicated")
    render "show"
  end

  def update
    @resource.assign_attributes(permitted_update_params)

    if @resource.save
      UpdateWorker.perform_async(resource.id.to_s)

      # TODO: when we fully migrate to the new fact check manager, remove this FlipFlop check
      if @resource.can_resend_fact_check? && Flipflop.enabled?(:fact_check_manager_api)
        update_fact_check
      else
        flash[:success] = "Edition updated successfully."
        redirect_to edition_path(@resource)
      end
    else
      @artefact = @resource.artefact
      render "show"
    end
  rescue StandardError => e
    Rails.logger.error "Error #{e.class} #{e.message}"
    @resource.errors.add(:show, "Due to a service problem, the edition couldn't be updated")
    render "show"
  end

  def resend_fact_check_email
    form = FactCheckRequestForm.new({ edition: @resource, user: current_user })
    if @resource.fact_check? && !@resource.can_resend_fact_check?
      flash.now[:danger] = FACT_CHECK_RESEND_UNAVAILABLE_MESSAGE
      render "secondary_nav_tabs/resend_fact_check_email_page"
    elsif !@resource.can_resend_fact_check?
      flash.now[:danger] = "Edition is not in a state where fact check emails can be re-sent"
      render "secondary_nav_tabs/resend_fact_check_email_page"
    elsif resend_fact_check_email_for_edition(resource, form)
      flash[:success] = "Fact check email re-sent"
      redirect_to edition_path(resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/resend_fact_check_email_page"
    end
  rescue GdsApi::HTTPErrorResponse => e
    Rails.logger.warn "Error resending fact check email for edition #{@resource.id}: #{e.class} #{e.message}"
    flash.now[:danger] = NotifyTeamOnlyError::MESSAGE
    render "secondary_nav_tabs/resend_fact_check_email_page"
  end

  def request_amendments
    if !@resource.can_request_amendments?
      flash.now[:danger] = "Edition is not in a state where amendments can be requested"
      render "secondary_nav_tabs/request_amendments_page"
    elsif request_amendments_for_edition(@resource, params[:comment])
      flash[:success] = "Amendments requested"
      redirect_to edition_path(resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/request_amendments_page"
    end
  end

  def no_changes_needed
    if !@resource.can_approve_review?
      flash.now[:danger] = "Edition is not in a state where a review can be approved"
      render "secondary_nav_tabs/no_changes_needed_page"
    elsif no_changes_needed_for_edition(@resource, params[:comment])
      flash[:success] = "2i approved"
      redirect_to edition_path(resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/no_changes_needed_page"
    end
  end

  def approve_fact_check
    if !@resource.can_approve_fact_check?
      flash.now[:danger] = "Edition is not in a state where fact check can be approved"
      render "secondary_nav_tabs/approve_fact_check_page"
    elsif approve_fact_check_for_edition(@resource, params[:comment])
      flash[:success] = "Fact check approved"
      redirect_to edition_path(resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/send_to_fact_check_page"
    end
  end

  def send_to_2i
    if !@resource.can_request_review?
      flash.now[:danger] = "Edition is not in a state where it can be sent to 2i"
      render "secondary_nav_tabs/send_to_2i_page"
    elsif send_to_2i_for_edition(@resource, params[:comment])
      flash[:success] = "Sent to 2i"
      redirect_to edition_path(resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/send_to_2i_page"
    end
  end

  def send_to_fact_check
    begin
      # TODO: Leave as is for now until retiring legacy flow, but why is this a variable and not hardcoded into send_to_fact_check_for_edition?
      comment = "Sent to fact check"

      # Separating this entirely from the legacy flow below for readability
      if Flipflop.enabled?(:fact_check_manager_api)
        @form = FactCheckRequestForm.new(
          permitted_fact_check_request_form_params.merge(
            edition: @resource,
            user: current_user,
          ),
        )

        unless @form.valid?(:send)
          render "secondary_nav_tabs/send_to_fact_check_page"
          return
        end

        if send_to_fact_check_for_edition(@resource, @form, comment)
          flash[:success] = "Sent to fact check"
          redirect_to edition_path(@resource)
        else
          flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
          render "secondary_nav_tabs/send_to_fact_check_email_preview_page"
        end
        return
      end

      # TODO: Delete this block when retiring legacy flow
      if !send_to_fact_check_params_valid?
        flash.now[:danger] = "Enter email addresses and/or customised message"
        render "secondary_nav_tabs/send_to_fact_check_page"
        return
      elsif legacy_send_to_fact_check_for_edition(@resource, params[:email_addresses], comment, params[:customised_message])
        flash[:success] = "Sent to fact check"
        redirect_to edition_path(resource)
        return
      end
    rescue HtmlRenderer::ContentBlockNotFoundError => e
      Rails.logger.warn "Content blocks not found when sending edition to fact check: #{e.embed_codes.join("\n")}"
      @missing_content_block_embed_codes = e.embed_codes
      render "secondary_nav_tabs/send_to_fact_check_page"
      return
    rescue StandardError => e
      if NotifyTeamOnlyError.matches?(e)
        Rails.logger.warn "Error sending edition #{@resource.id} to fact check: #{e.class} #{e.message}"
        flash.now[:danger] = NotifyTeamOnlyError::MESSAGE
        render "secondary_nav_tabs/send_to_fact_check_email_preview_page"
        return
      end

      raise if e.is_a?(Notifications::Client::BadRequestError)

      Rails.logger.error "Error sending edition #{@resource.id} to fact check: #{e.class} #{e.message}"
      GovukError.notify(e, extra: { edition_id: @resource.id })
    end
    flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
    render "secondary_nav_tabs/send_to_fact_check_page"
  end

  def send_to_fact_check_email_preview_page
    @form ||= FactCheckRequestForm.new(
      permitted_fact_check_request_form_params.merge(
        edition: @resource,
        user: current_user,
      ),
    )

    if @form.valid?(:send)
      render "secondary_nav_tabs/send_to_fact_check_email_preview_page"
    else
      render "secondary_nav_tabs/send_to_fact_check_page"
    end
  end

  def skip_review
    if !@resource.can_skip_review?
      flash.now[:danger] = "Edition is not in a state where review can be skipped"
      render "secondary_nav_tabs/skip_review_page"
    elsif skip_review_for_edition(@resource, params[:comment])
      flash[:success] = "2i review skipped"
      redirect_to edition_path(resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/skip_review_page"
    end
  end

  def schedule
    if !@resource.can_schedule_for_publishing?
      flash.now[:danger] = "Edition is not in a state where it can be scheduled for publishing"
      render "secondary_nav_tabs/schedule_page"
    elsif params[:publish_at_1i].empty? || params[:publish_at_2i].empty? || params[:publish_at_3i].empty? || params[:publish_at_4i].empty? || params[:publish_at_5i].empty?
      flash.now[:danger] = "Select a future time and/or date to schedule publication."
      render "secondary_nav_tabs/schedule_page"
    else
      publish_at = Time.zone.local(params[:publish_at_1i].to_i, params[:publish_at_2i].to_i, params[:publish_at_3i].to_i, params[:publish_at_4i].to_i, params[:publish_at_5i].to_i)

      if publish_at.present? && publish_at < Time.zone.now
        flash.now[:danger] = "Select a future time and/or date to schedule publication."
        render "secondary_nav_tabs/schedule_page"
      elsif schedule_for_edition(@resource, params[:comment], publish_at)
        flash[:success] = "Scheduled to publish at #{publish_at.to_fs(:govuk_date)}"
        redirect_to edition_path(resource)
      else
        flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
        render "secondary_nav_tabs/schedule_page"
      end
    end
  end

  def send_to_publish
    if !@resource.can_publish?
      flash.now[:danger] = "Edition is not in a state where it can be published"
      render "secondary_nav_tabs/send_to_publish_page"
    elsif send_to_publish_for_edition(@resource, params[:comment])
      flash[:success] = "Published"
      redirect_to edition_path(@resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/send_to_publish_page"
    end
  end

  def cancel_scheduled_publishing
    if !@resource.can_cancel_scheduled_publishing?
      flash.now[:danger] = "Edition is not in a state where scheduling can be cancelled"
      render "secondary_nav_tabs/cancel_scheduled_publishing_page"
    elsif cancel_scheduled_publishing_for_edition(@resource, params[:comment])
      flash[:success] = "Scheduling cancelled"
      redirect_to edition_path(@resource)
    else
      flash.now[:danger] = SERVICE_REQUEST_ERROR_MESSAGE
      render "secondary_nav_tabs/cancel_scheduled_publishing_page"
    end
  end

  def history
    artefact = @resource.artefact
    @update_events = HostContentUpdateEvent.all_for_artefact(artefact) || []
    render action: "show"
  end

  def related_external_links
    render action: "show"
  end

  def update_related_external_links
    artefact = resource.artefact

    if params.key?("artefact")
      artefact.assign_attributes(permitted_external_links_params)

      if artefact.save
        flash[:success] = "Related links updated."
      else
        flash[:danger] = artefact.errors.full_messages.join("\n")
      end
    else
      flash[:danger] = "There aren't any external related links yet"
    end

    redirect_to related_external_links_edition_path(@resource.id)
  end

  def confirm_unpublish
    if redirect_url.blank? || validate_redirect(redirect_url)
      render "secondary_nav_tabs/confirm_unpublish"
    else
      error_message = "Redirect path is invalid. #{description(resource)} can not be unpublished."
      @resource.errors.add(:redirect_url, error_message)
      render "show"
    end
  end

  def process_unpublish
    artefact = @resource.artefact

    success = unpublish_edition(artefact)
    if success
      notice = "Content unpublished"
      notice << " and redirected" if redirect_url.present?
      flash[:success] = notice
      redirect_to root_path
    else
      render_confirm_page_with_error
    end
  rescue StandardError
    render_confirm_page_with_error
  end

  def skip_fact_check
    if progress_edition(resource, {
      request_type: "skip_fact_check",
      comment: "Fact check skipped by request.",
    })
      flash[:success] = @command.status_message
    else
      flash[:danger] = @command.status_message
    end

    redirect_to edition_path(resource)
  end

  def diff
    @comparison = @resource.previous_siblings.last
  end

  def confirm_destroy
    render "secondary_nav_tabs/confirm_destroy"
  end

  def add_edition_note
    render "secondary_nav_tabs/add_edition_note"
  end

  def update_important_note
    render "secondary_nav_tabs/update_important_note"
  end

  def destroy
    @resource.destroy!
    flash[:success] = "Edition deleted"
    redirect_to root_url
  rescue StandardError
    flash[:danger] = downstream_error_message(:deleted)
    render "secondary_nav_tabs/confirm_destroy"
  end

  def edit_assignee
    render "secondary_nav_tabs/edit_assignee_page"
  end

  def edit_reviewer
    render "secondary_nav_tabs/edit_reviewer_page"
  end

  def update_assignee
    assignee_id = params.require(:assignee_id)

    if update_assignment(@resource, assignee_id)
      flash[:success] = "Assigned person updated."
      redirect_to edition_path
    else
      render "secondary_nav_tabs/edit_assignee_page"
    end
  rescue ActionController::ParameterMissing
    flash.now[:danger] = "Select a person to assign"
    render "secondary_nav_tabs/edit_assignee_page"
  rescue StandardError => e
    Rails.logger.error "Error #{e.class} #{e.message}"
    flash.now[:danger] = "Due to a service problem, the assigned person couldn't be saved"
    render "secondary_nav_tabs/edit_assignee_page"
  end

  def update_reviewer
    reviewer_id = if params["reviewer_id"] == "none"
                    nil
                  else
                    params.require(:reviewer_id)
                  end

    @resource.assign_attributes(reviewer: reviewer_id)

    if @resource.save
      flash[:success] = if @resource.reviewer == current_user.name
                          "You are now the 2i reviewer of this edition"
                        elsif @resource.reviewer.nil?
                          "2i reviewer removed"
                        else
                          "<span class='ga4-redacted'>#{@resource.reviewer}</span> is now the 2i reviewer of this edition"
                        end

      redirect_to edition_path
    else
      flash.now[:danger] = "The selected 2i reviewer could not be saved."
      render "secondary_nav_tabs/edit_reviewer_page"
    end
  rescue ActionController::ParameterMissing
    flash.now[:danger] = "Select a person to assign"
    render "secondary_nav_tabs/edit_reviewer_page"
  rescue StandardError => e
    Rails.logger.error "Error #{e.class} #{e.message}"
    flash.now[:danger] = "Due to a service problem, the reviewer couldn’t be saved."
    render "secondary_nav_tabs/edit_reviewer_page"
  end

protected

  def setup_view_paths
    setup_view_paths_for(resource)
  end

private

  def update_fact_check
    form = FactCheckRequestForm.new({ edition: @resource, user: current_user })

    unless form.valid?(:update) && Services.fact_check_manager_api.patch_update_content(**form.update_content_payload)
      Rails.logger.error "Request form validation errors: #{form.errors.full_messages.join(', ')}"
      flash.now[:danger] = FACT_CHECK_SERVICE_REQUEST_ERROR_MESSAGE
      render "show"
      return
    end
  rescue GdsApi::HTTPErrorResponse => e
    Rails.logger.error "API Error Response for Edition id #{@resource.id}: #{e.class} #{e.message}"
    flash.now[:danger] = FACT_CHECK_SERVICE_REQUEST_ERROR_MESSAGE
    render "show"
  else
    flash[:success] = "Edition updated successfully. <br> Fact check request updated."
    redirect_to edition_path(@resource)
  end

  def populate_tagging_form_values_from_publishing_api
    @tagging_update_form_values = Tagging::TaggingUpdateForm.build_from_publishing_api(
      @resource.artefact.content_id,
      @resource.artefact.language,
    )
  end

  def request_amendments_for_edition(resource, comment)
    progress_edition(resource, { request_type: "request_amendments", comment: comment })
  end

  def no_changes_needed_for_edition(resource, comment)
    progress_edition(resource, { request_type: "approve_review", comment: comment })
  end

  def resend_fact_check_email_for_edition(resource, fact_check_request_form)
    progress_edition(resource, { request_type: "resend_fact_check", fact_check_request_form: })
  end

  def send_to_2i_for_edition(resource, comment)
    progress_edition(resource, { request_type: "request_review", comment: comment })
  end

  def legacy_send_to_fact_check_for_edition(resource, email_addresses, comment, customised_message = "")
    progress_edition(resource, { request_type: "send_fact_check", comment: comment, email_addresses: email_addresses, customised_message: customised_message })
  end

  def send_to_fact_check_for_edition(resource, fact_check_request_form, comment)
    progress_edition(resource, { request_type: "send_fact_check", comment:, email_addresses: fact_check_request_form.email_addresses, api_payload: fact_check_request_form.post_new_request_payload })
  end

  def skip_review_for_edition(resource, comment)
    progress_edition(resource, { request_type: "skip_review", comment: comment })
  end

  def schedule_for_edition(resource, comment, publish_at)
    progress_edition(resource, { request_type: "schedule_for_publishing", comment: comment, publish_at: publish_at })
  end

  def send_to_publish_for_edition(resource, comment)
    publish_succeeded = progress_edition(resource, { request_type: "publish", comment: comment })
    PublishWorker.perform_async(resource.id.to_s) if publish_succeeded
    publish_succeeded
  end

  def cancel_scheduled_publishing_for_edition(resource, comment)
    progress_edition(resource, { request_type: "cancel_scheduled_publishing", comment: comment })
  end

  def approve_fact_check_for_edition(resource, comment)
    progress_edition(resource, { request_type: "approve_fact_check", comment: comment })
  end

  def progress_edition(resource, options)
    @command = EditionProgressor.new(resource, current_user)
    @command.progress(options)
  end

  def send_to_fact_check_params_valid?
    params[:email_addresses].present? && !invalid_email_addresses?(params[:email_addresses]) && params[:customised_message].present?
  end

  def invalid_email_addresses?(addresses)
    email_regex = /\A[\w+\-%.']+@[a-z\d-]+(\.[a-z\d-]+)*\.[a-z]+\z/
    addresses.split(",").any? do |address|
      !address.to_s.strip.match?(email_regex)
    end
  end

  def unpublish_edition(artefact)
    params["redirect_url"].strip.empty? ? UnpublishService.call(artefact, current_user) : UnpublishService.call(artefact, current_user, redirect_url)
  end

  def render_confirm_page_with_error
    @resource.errors.add(:unpublish, downstream_error_message(:unpublished))
    render "secondary_nav_tabs/confirm_unpublish"
  end

  def downstream_error_message(action)
    "Due to a service problem, the edition couldn't be #{action}"
  end

  def locale_to_language(locale)
    case locale
    when "en"
      "English"
    when "cy"
      "Welsh"
    else
      ""
    end
  end

  def validate_redirect(redirect_url)
    regex = /(\/([a-z0-9]+-)*[a-z0-9]+)+/
    redirect_url =~ regex
  end

  def make_govuk_url_relative(url = "")
    url.sub(%r{^(https?://)?(www\.)?gov\.uk/}, "/")
  end

  def redirect_url
    make_govuk_url_relative params["redirect_url"]
  end

  def description(resource)
    resource.format.underscore.humanize
  end

  def progress_action_param
    params[:edition][:activity][:request_type]
  rescue StandardError
    nil
  end

  def permitted_update_params
    subtype = @resource.editionable.class.to_s.underscore.to_sym
    params.require(:edition).permit(type_specific_params(subtype) + common_params)
  end

  def permitted_fact_check_request_form_params
    return {} if params[:fact_check_request_form].blank?

    params.require(:fact_check_request_form).permit(:email_addresses,
                                                    :reason_for_change,
                                                    :zendesk_number,
                                                    :deadline_3i,
                                                    :deadline_2i,
                                                    :deadline_1i)
  end

  def type_specific_params(subtype)
    case subtype
    when :place_edition
      %i[
        place_type
        introduction
        more_information
        need_to_know
      ]
    when :transaction_edition
      %i[
        introduction
        start_button_text
        will_continue_on
        link
        more_information
        alternate_methods
        need_to_know
      ]
    when :local_transaction_edition
      [
        :lgil_code,
        :introduction,
        :cta_text,
        :more_information,
        :need_to_know,
        :before_results,
        :after_results,
        { scotland_availability_attributes: %i[authority_type alternative_url] },
        { wales_availability_attributes: %i[authority_type alternative_url] },
        { northern_ireland_availability_attributes: %i[authority_type alternative_url] },
      ]
    when :completed_transaction_edition
      %i[
        body
        promotion_choice
        promotion_choice_url
        promotion_choice_url_organ_donor
        promotion_choice_url_bring_id_to_vote
        promotion_choice_url_mot_reminder
        promotion_choice_url_electric_vehicle
        promotion_choice_opt_in_url
        promotion_choice_opt_out_url
      ]
    when :guide_edition
      [
        :hide_chapter_navigation,
        { parts_attributes: %i[id title slug body] },
      ]
    else
      # answer_edition, help_page_edition
      [
        :body,
      ]
    end
  end

  def common_params
    %i[
      title
      overview
      in_beta
      change_note
      major_change
    ]
  end

  def permitted_external_links_params
    params.require(:artefact).permit(external_links_attributes: %i[title url id _destroy])
  end

  def require_destroyable
    return if @resource.can_destroy?

    flash[:danger] = "Cannot delete a #{description(@resource).downcase} that has ever been published."
    redirect_to edition_path(@resource)
  end

  def require_schedulable
    return if @resource.can_schedule_for_publishing?

    flash[:danger] = "Cannot schedule an edition that is not ready."
    redirect_to edition_path(@resource)
  end

  def require_can_send_fact_check
    return if @resource.can_send_fact_check?

    flash[:danger] = "Edition is not in a state where it can be sent to fact check"
    redirect_to edition_path(@resource)
  end

  def require_assignee_editable
    return if can_update_assignee?(@resource)

    flash[:danger] = "Cannot edit the assignee of an edition that has been published."
    redirect_to edition_path(@resource)
  end

  def require_reviewer_editable
    return if can_update_reviewer?(@resource)

    flash[:danger] = "Cannot edit the reviewer of an edition that is not in review."
    redirect_to edition_path(@resource)
  end

  def update_assignment(edition, assignee_id)
    return true if assignee_id == edition.assigned_to_id

    if assignee_id == "none"
      current_user.unassign(edition)
      return true
    end

    assignee = User.where(id: assignee_id).first
    raise StandardError, "An attempt was made to assign non-existent user '#{assignee_id}' to edition '#{edition.id}'." unless assignee

    if assignee.has_editor_permissions?(@resource)
      current_user.assign(edition, assignee)
      return true
    end

    flash.now[:danger] = "Chosen assignee does not have correct editor permissions."
    false
  end

  def require_skip_review_permission
    return if current_user.skip_review?

    flash[:danger] = "You do not have correct editor permissions for this action."
    redirect_to edition_path(resource)
  end

  def content_blocks_not_found_message(error)
    "Cannot send to fact check. These content blocks could not be found: #{error.embed_codes.join("\n")}"
  end
end
