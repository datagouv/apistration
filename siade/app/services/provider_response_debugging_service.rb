class ProviderResponseDebuggingService
  HEADER_NAME = 'X-Debug-Provider-Response'.freeze

  def initialize(user, request)
    @user = user
    @request = request
  end

  def enable?
    asked_by_header? && ip_restricted_back_office_token?
  end

  private

  attr_reader :user, :request

  def asked_by_header?
    request.headers[HEADER_NAME].present?
  end

  def ip_restricted_back_office_token?
    user.present? &&
      user.back_office? &&
      restricted_by_own_ips?
  end

  def restricted_by_own_ips?
    user.allowed_ips.present? || user.token_allowed_ips.present?
  end
end
