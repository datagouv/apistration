module AuthorizationRequestPage
  extend ActiveSupport::Concern

  MODAL_FRAME = 'main-modal-content'.freeze

  private

  def render_authorization_request_page(authorization_request, status: :ok)
    @authorization_request = authorization_request
    @tokens = authorization_request.tokens.includes(:creator).order(created_at: :desc).decorate
    @active_tokens = @tokens.select(&:active?).sort_by(&:card_end_timestamp)
    @simple_view_token = chosen_active_token || @active_tokens.first
    @expired_token_to_extend = expired_token_to_extend
    load_delegations_data

    render 'shared/authorization_requests/show', status:
  end

  def render_token_form(authorization_request, form, status: :ok, **locals)
    @authorization_request = authorization_request
    locals = { form:, form_locals: locals.merge(authorization_request:) }

    if turbo_frame_request_id == MODAL_FRAME
      render 'shared/authorization_requests/token_form_modal', locals:, status:, layout: false
    else
      render 'shared/authorization_requests/token_form_page', locals:, status:
    end
  end

  def chosen_active_token
    @active_tokens.find { |token| token.id.to_s == params[:token_id] }
  end

  def expired_token_to_extend
    token = @authorization_request.expired_token_to_extend
    return unless token && policy(token).extend?

    @tokens.find { |decorated| decorated.id == token.id }
  end

  def load_delegations_data
    @active_delegations = @authorization_request.editor_delegations.active.includes(:editor)
    @available_editors = @authorization_request.available_editors_for_delegation
  end
end
