class Admin::AuthorizationRequestsController < AdminController
  def index
    @search = params[:search].to_s
    @authorization_requests = AuthorizationRequest.for_api(namespace).matching(@search).includes(:demandeur).order(created_at: :desc).page(params[:page])
    @searched_editors = Editor.allowing_ip(@search).order(:name)
    @ids_delegated_to_searched_editors = ids_delegated_to(@searched_editors)
  end

  def show
    @authorization_request = AuthorizationRequest.for_api(namespace).find(params.expect(:id))
    @section = AdminAuthorizationRequestSection.find(params.fetch(:onglet, nil))
    @traffic_window = AdminTrafficWindow.find(params.fetch(:fenetre, nil))
    @security_settings = @authorization_request.security_settings || AuthorizationRequestSecuritySettings.new
  end

  private

  def ids_delegated_to(editors)
    EditorDelegation.active.where(editor: editors, authorization_request_id: @authorization_requests.map(&:id)).pluck(:authorization_request_id)
  end
end
