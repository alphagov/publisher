class EventMailer < ApplicationMailer
  include PathsHelper

  helper(PathsHelper)
  helper(WorkingDaysHelper)

  def skip_review(action, recipient_email)
    @action = action
    @edition = action.edition
    @edition_url = edition_url(@edition.id, host: Plek.find("publisher"), external: true)
    view_mail(
      template_id,
      to: recipient_email,
      subject: "[PUBLISHER] Review has been skipped on #{@edition.title}",
    )
  end

  def request_fact_check(action, recipient_email)
    @edition = action.edition
    fact_check_prefix = Publisher::Application.fact_check_config.subject_prefix
    reply_to_id = Publisher::Application.fact_check_config.reply_to_id

    @customised_message = action.customised_message

    params = {
      to: recipient_email,
      subject: "‘[#{@edition.title}]’ GOV.UK preview of new edition [#{fact_check_prefix}#{@edition.id}]",
    }
    params[:reply_to_id] = reply_to_id if reply_to_id.present?

    view_mail(template_id, **params)
  end
end
