module AuthorizationRequestAllowedIpsChangeRequests
  extend ActiveSupport::Concern

  included do
    before_action :set_authorization_request

    include AllowedIpsChangeRequestsManagement
  end

  private

  def set_authorization_request
    authorization_request = current_user.authorization_requests.where(api: request_api).viewable_by_users.find(params.expect(:authorization_request_id))

    @authorization_request = authorize(authorization_request, :request_allowed_ips_change?)
  end

  def request_target = @authorization_request

  def request_api = namespace.slice(4..-1)

  def return_path = authorization_request_path(id: @authorization_request.id)

  def form_template = 'shared/allowed_ips_change_requests/new'
end
