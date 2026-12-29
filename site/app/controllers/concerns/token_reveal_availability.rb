module TokenRevealAvailability
  extend ActiveSupport::Concern

  private

  def ensure_token_reveal_available
    return if FeatureFlags.token_reveal?
    return render_token_reveal_unavailable_modal if turbo_frame_request_id == AuthorizationRequestPage::MODAL_FRAME

    info_message(
      title: t('shared.tokens.reveal_unavailable.title'),
      description: token_reveal_unavailable_description
    )
    redirect_to user_signed_in? ? authorization_requests_path : login_path
  end

  def token_reveal_unavailable_description
    t('shared.tokens.reveal_unavailable.description')
  end

  def render_token_reveal_unavailable_modal
    render 'shared/tokens/reveal_unavailable_modal', layout: false, status: :forbidden
  end
end
