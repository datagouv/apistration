class Admin::AuthorizationRequestDailyCapExceptionsController < AdminController
  def create
    result = Admin::DailyCapExceptions::Create.call(authorization_request:, daily_cap_exception_params:, admin: true_user, namespace:)

    if result.success?
      success_message(title: 'Exception au plafond journalier ajoutée')
      redirect_to_section
    else
      render_failure(result)
    end
  end

  def destroy
    result = Admin::DailyCapExceptions::Destroy.call(authorization_request:, daily_cap_exception_id: params.expect(:id), admin: true_user, namespace:)

    if result.success?
      success_message(title: 'Exception au plafond journalier retirée')
    else
      error_message(title: 'Exception au plafond journalier non retirée')
    end

    redirect_to_section
  end

  private

  def redirect_to_section
    redirect_to admin_authorization_request_path(authorization_request, onglet: 'securite', anchor: 'plafond-journalier')
  end

  def render_failure(result)
    @section = AdminAuthorizationRequestSection.find('securite')
    @security_settings = authorization_request.security_settings || AuthorizationRequestSecuritySettings.new
    @daily_cap_exception = result.daily_cap_exception
    error_message(title: "Exception au plafond journalier refusée : #{result.message}")
    flash.discard(:error)
    render 'admin/authorization_requests/show', status: :unprocessable_content
  end

  def authorization_request
    @authorization_request ||= AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
  end

  def daily_cap_exception_params
    params.expect(daily_cap_exception: %i[scope daily_limit starts_on ends_on reason comment])
  end
end
