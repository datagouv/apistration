class Admin::AuthorizationRequestEditorDelegationsController < AdminController
  def create
    result = Admin::EditorDelegations::Create.call(authorization_request:, editor_id: params[:editor_id], admin: true_user, namespace:)

    flash_result(result)
    redirect_to admin_authorization_request_path(result.authorization_request)
  end

  private

  def authorization_request
    AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
  end

  def flash_result(result)
    if result.success?
      success_message(title: "Habilitation déléguée à #{result.delegation.editor.name}")
    else
      error_message(title: result.message)
    end
  end
end
