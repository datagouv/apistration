module TokenMailersCommons
  extend ActiveSupport::Concern

  included do
    before_action :attach_logos
    helper_method :token_extendable?
  end

  include FriendlyDateHelper
  include Rails.application.routes.url_helpers

  def expiration_notice
    assign_expiring_token(params[:token])
    @days = params[:days]
    @expired = @days.zero?

    mail(
      to: @authorization_request.users.map(&:email).compact_blank.uniq,
      subject: t("mailers.token_mailer.expiration_notice.subject_#{params[:days]}", name: @token.name, external_id: @authorization_request.external_id)
    )
  end

  def magic_link(magic_link, host)
    @magic_link = magic_link
    @host = host

    to = magic_link.email
    subject = t('mailers.token_mailer.magic_link.subject', api_name: api_full_name)

    mail(to:, subject:)
  end

  def banned
    assign_expiring_token(params[:token])
    @comment = params[:comment]
    @intitule = @authorization_request.intitule
    @blacklisted_at = Time.at(@token.blacklisted_at).in_time_zone.strftime('%d/%m/%Y')
    @effective = @token.blacklisted?

    mail(to: params[:recipients], subject: banned_subject)
  end

  def created
    contact_token_email(:created)
  end

  def revoked
    contact_token_email(:revoked)
  end

  def extended
    @expiration_date = Time.at(params[:token].exp).in_time_zone.strftime('%d/%m/%Y')
    contact_token_email(:extended)
  end

  private

  def banned_subject
    details = { name: @token.name, external_id: @authorization_request.external_id, date: @blacklisted_at }

    @effective ? t('mailers.token_mailer.banned.subject_effective', **details) : t('mailers.token_mailer.banned.subject', **details)
  end

  def token_extendable?
    @token.extendable? &&
      @authorization_request.eligible_for_token_creation? &&
      AuthorizationRequest.viewable_by_users.exists?(@authorization_request.id)
  end

  def assign_expiring_token(token)
    @token = token
    @authorization_request = token.authorization_request
    @authorization_request_url = authorization_request_url(id: @authorization_request.id)
    @expiration_date = Time.at(token.exp).in_time_zone.strftime('%d/%m/%Y')
  end

  def contact_token_email(event)
    @token = params[:token]
    @actor = params[:actor]
    @authorization_request = @token.authorization_request

    mail(
      to: params[:recipients],
      subject: t("mailers.token_mailer.#{event}.subject", name: @token.name, external_id: @authorization_request.external_id)
    )
  end
end
