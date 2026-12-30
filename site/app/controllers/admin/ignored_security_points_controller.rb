class Admin::IgnoredSecurityPointsController < AdminController
  before_action :load_authorization_request
  before_action :load_point

  def new; end

  def create
    result = Admin::AuthorizationRequests::IgnoreSecurityPoint.call(
      authorization_request: @authorization_request, security_point: @point, reviewed_facts: Array(params[:facts]), reason: params[:reason].to_s.strip, admin: true_user, namespace:
    )
    flash_result(result, 'Point ignoré pendant 3 mois')

    redirect_to result.success? ? admin_security_reviews_path(filters) : new_admin_authorization_request_ignored_security_point_path(@authorization_request, key: @point.key, **filters)
  end

  private

  def load_authorization_request
    @authorization_request = AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
  end

  def load_point
    @point = SecurityReview.new(namespace, authorization_requests: AuthorizationRequest.where(id: @authorization_request)).entries.first&.point(params[:key])
    return if @point&.ignorable?

    error_message(title: "Ce point n'est plus à traiter")
    redirect_to admin_security_reviews_path(filters)
  end

  def filters
    helpers.security_review_filters
  end
end
