class Admin::AuthorizationRequestsController < AdminController
  def index
    @q = AuthorizationRequest.for_api(namespace).ransack(params[:q])
    @authorization_requests = @q.result.includes(:demandeur).order(created_at: :desc).page(params[:page])
  end

  def show
    @authorization_request = AuthorizationRequest.for_api(namespace).find(params.expect(:id))
    @section = AdminAuthorizationRequestSection.find(params.fetch(:onglet, nil))
    @traffic_window = AdminTrafficWindow.find(params.fetch(:fenetre, nil))
    @security_settings = @authorization_request.security_settings || AuthorizationRequestSecuritySettings.new
  end
end
