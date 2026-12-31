class RackAttack::ReportBlockedCall < ApplicationInteractor
  MESSAGES = {
    'ip_not_allowed' => 'IP not in the allowed list',
    'country_not_allowed' => 'IP located abroad',
    'authorization_request_suspended' => 'habilitation suspended'
  }.freeze

  REPORTING_PERIOD = 1.hour
  MAX_REPORTS_PER_PERIOD = 10

  REPORTED_DETAILS = %i[reason jti credential_type datapass_id editor_id delegation_id ip].freeze

  def call
    return unless MESSAGES.key?(reason)
    return unless reportable_in_period?

    MonitoringService.instance.track_blocked_call(
      "Call blocked, #{MESSAGES.fetch(reason)}: #{caller_name}",
      details,
      fingerprint: ['blocked-ip', reason, habilitation_key]
    )
  rescue StandardError => e
    Rails.logger.error("Blocked call not reported to Sentry (#{e.class.name})")
  end

  private

  def reportable_in_period?
    blocked_calls_in_period.between?(1, MAX_REPORTS_PER_PERIOD)
  end

  def blocked_calls_in_period
    Rack::Attack.cache.store.increment(
      [Rack::Attack.cache.prefix, 'blocked-ip-report', reason, habilitation_key, request.ip].join(':'),
      1,
      expires_in: REPORTING_PERIOD
    ).to_i
  end

  def caller_name
    return "DataPass #{details[:datapass_id]}" if details[:datapass_id].present?
    return "editor #{user.editor_name}, no habilitation resolved" if user.authorization_request_id.nil?

    "habilitation #{user.authorization_request_id}, no DataPass number"
  end

  def details
    @details ||= RackAttack::TrackBlockedRequest.blocked_details(request).slice(*REPORTED_DETAILS).merge(
      ip_country: ForeignIpControl.new(request).country,
      editor_name: user.editor_name,
      editor_siret: user.editor_siret,
      endpoint:,
      request_id: request.env['action_dispatch.request_id']
    ).compact
  end

  def endpoint
    rate_limiting_service.extract_endpoint_from_url(request.url).values_at(:controller, :action).compact.join('#').presence
  end

  def habilitation_key
    @habilitation_key ||= rate_limiting_service.authorization_request_discriminator(request)
  end

  def rate_limiting_service
    @rate_limiting_service ||= RateLimitingService.new
  end

  def reason
    @reason ||= RackAttack::TrackBlockedRequest.reason(request.env)
  end

  def user
    RackAttack::TrackBlockedRequest.resolved_user(request)
  end

  def request
    context.request
  end
end
