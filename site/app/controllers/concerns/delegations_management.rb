module DelegationsManagement
  extend ActiveSupport::Concern

  EDITOR_ERROR_ID = 'delegation_editor_error'.freeze

  included do
    before_action :set_authorization_request
  end

  def create
    result = EditorDelegation::Grant.call(
      authorization_request: @authorization_request,
      editor_id: params[:editor_id]
    )

    if result.success?
      success_message(title: t('concerns.delegations_management.create.success.title'))
    else
      error_message(title: result.message, id: EDITOR_ERROR_ID)
    end

    redirect_to authorization_request_path(@authorization_request)
  end

  def destroy
    result = EditorDelegation::Withdraw.call(
      authorization_request: @authorization_request,
      delegation_id: params[:id]
    )

    if result.success?
      success_message(title: t('concerns.delegations_management.destroy.success.title'))
    else
      error_message(title: result.message)
    end

    redirect_to authorization_request_path(@authorization_request)
  end

  private

  def set_authorization_request
    @authorization_request = current_user
      .authorization_requests
      .where(api:)
      .find(params.expect(:authorization_request_id))
  end

  def api
    namespace.slice(4..-1)
  end
end
