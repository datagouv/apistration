module TransferTokensManagement
  def new
    @token = Token.find(params.expect(:id))

    render 'shared/transfer_tokens/new'
  end

  def create
    @token = Token.find(params.expect(:id))
    return head :forbidden unless access_allowed_for_current_user?

    if organizer.success?
      success_message(title: t('shared.transfer_tokens.create.success.title', target_email:))
      redirect_to authorization_requests_path
    else
      @email_error = t('shared.transfer_tokens.create.error.title', support_email: t("#{namespace}.support_email"))
      render_new_in_modal
    end
  end

  private

  def render_new_in_modal
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace('main-modal-content', template: 'shared/transfer_tokens/new'), status: :unprocessable_content }
      format.html { render 'shared/transfer_tokens/new', status: :unprocessable_content }
    end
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

  def access_allowed_for_current_user?
    @token.demandeurs.include?(current_user)
  end
end
