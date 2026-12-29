class ScheduleAuthorizationRequestEmailJob < ApplicationJob
  queue_as :default

  attr_reader :authorization_request

  def perform(authorization_request_id, authorization_request_status, template_name, recipients, update: false)
    @authorization_request = AuthorizationRequest.find_by(id: authorization_request_id)

    return if authorization_request.blank?
    return if authorization_request_status_changed?(authorization_request_status)
    return if recipients[:to].blank?

    mailer_klass.public_send(
      current_template_name(template_name),
      build_mailer_params(recipients).merge(update: update || template_name.start_with?('update_'))
    ).deliver_later
  end

  private

  def current_template_name(template_name)
    name = template_name.delete_prefix('update_')
    name.start_with?('embarquement_valide') ? 'demande_validee' : name
  end

  def build_mailer_params(recipients)
    {
      authorization_request:
    }.merge(recipients)
  end

  def mailer_klass
    "#{api_klass}::AuthorizationRequestMailer".constantize
  end

  def api_klass
    "API#{@authorization_request.api.classify}".constantize
  end

  def authorization_request_status_changed?(authorization_request_status)
    authorization_request.status != authorization_request_status &&
      new_status_nomenclature[authorization_request.status] != authorization_request_status
  end

  def new_status_nomenclature
    {
      'pending' => 'draft',
      'modification_pending' => 'changes_requested',
      'sent' => 'submitted',
      'validated' => 'validated',
      'refused' => 'refused'
    }.freeze
  end
end
