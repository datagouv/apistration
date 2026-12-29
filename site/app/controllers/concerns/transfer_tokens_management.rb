module TransferTokensManagement
  extend ActiveSupport::Concern
  include TokenModalDenial
  include TokenRevealAvailability

  included do
    before_action :ensure_token_reveal_available
  end

  def new
    @token = authorize(current_user.tokens.find(params.expect(:id)), :transfer?)

    render 'shared/transfer_tokens/new'
  end

  def create
    @token = Token.find(params.expect(:id))

    if transfer_allowed?
      if organizer.success?
        success_message(title: t('shared.transfer_tokens.create.success.title', target_email:))
      else
        error_message(title: t('shared.transfer_tokens.create.error.title', support_email: t("#{namespace}.support_email")))
      end

      redirect_to authorization_requests_path
    else
      deny_transfer
    end
  end

  private

  def deny_transfer
    token_modal_request? ? render_token_modal_denial(:forbidden) : head(:forbidden)
  end

  def transfer_allowed?
    TokenPolicy.new(current_user, @token).transfer?
  end

  def organizer
    @organizer ||= Token::DeliverMagicLinkToEmail.call(
      email: target_email,
      token_id: @token.id,
      expires_at: 4.hours.from_now,
      host: request.host
    )
  end

  def target_email
    params[:email]
  end
end
