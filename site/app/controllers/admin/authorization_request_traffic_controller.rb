class Admin::AuthorizationRequestTrafficController < AdminController
  def show
    @section = traffic_section
    @window = AdminTrafficWindow.find(params.fetch(:fenetre, nil))
    @authorization_request = AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
    @rows = Admin::AuthorizationRequestTrafficQuery.new(@authorization_request, @window).call(@section)

    render layout: false
  rescue ActiveRecord::QueryCanceled
    render 'timeout', layout: false
  end

  private

  def traffic_section
    Admin::AuthorizationRequestTrafficQuery::SECTIONS.find { |section| section == params[:section] } || raise(ActionController::BadRequest)
  end
end
