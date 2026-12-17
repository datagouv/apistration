class Admin::AuthorizationRequestEditorDelegationsController < AdminController
  def create
    change_delegation(Admin::EditorDelegations::Create, 'Habilitation déléguée à', editor_id: params[:editor_id])
  end

  def destroy
    change_delegation(Admin::EditorDelegations::Destroy, 'Délégation révoquée pour', delegation_id: params[:id])
  end

  private

  def change_delegation(organizer, success_title, **delegation_params)
    result = organizer.call(authorization_request:, admin: true_user, namespace:, **delegation_params)

    flash_result(result, success_title)
    redirect_to admin_authorization_request_path(result.authorization_request)
  end

  def authorization_request
    AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
  end

  def flash_result(result, success_title)
    if result.success?
      success_message(title: "#{success_title} #{result.delegation.editor.name_with_siret}")
    else
      error_message(title: result.message)
    end
  end
end
