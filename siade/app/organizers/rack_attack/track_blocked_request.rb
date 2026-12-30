class RackAttack::TrackBlockedRequest < ApplicationOrganizer
  include SecurityEvent::Tracking

  BLOCKLIST_REASONS = {
    'JWT blacklist' => 'blacklisted',
    'Suspended authorization request' => 'authorization_request_suspended',
    'IP whitelist' => 'ip_not_allowed',
    'IP country' => 'country_not_allowed'
  }.freeze

  tracks_security_event 'api.request.blocked',
    target_type: ->(context) { 'editor_token' if resolved_user(context.request)&.editor? },
    target_id: ->(context) { resolved_user(context.request)&.jti },
    target_fields: ->(context) { readable_target(resolved_user(context.request)) },
    computed_details: ->(context) { blocked_details(context.request) }

  organize RackAttack::ReportBlockedCall, SecurityEvent::Track

  def self.blocked_details(request)
    user = resolved_user(request)

    {
      outcome: 'denied',
      reason: reason(request.env),
      rule: request.env['rack.attack.matched'],
      **credential_details(user, request.env[UserResolutionMiddleware::DELEGATION_ENV_KEY]),
      ip: request.ip,
      ip_country: request.env[ForeignIpControl::COUNTRY_ENV_KEY],
      method: request.request_method,
      path: SecurityEvent.filtered_path(request.path),
      user_agent: request.user_agent
    }
  end

  def self.readable_target(user)
    return {} if user.nil?
    return { editor_name: user.editor_name, editor_siret: user.editor_siret } if user.editor?

    { datapass_id: user.datapass_id }
  end

  def self.reason(env)
    return 'throttled' if env['rack.attack.match_type'] == :throttle

    BLOCKLIST_REASONS.fetch(env['rack.attack.matched'], env['rack.attack.matched'])
  end

  def self.credential_details(user, delegation)
    return {} if user.nil?

    {
      jti: user.jti,
      credential_type: user.token_type || 'token',
      datapass_id: delegation ? delegation.authorization_request.external_id : user.datapass_id,
      editor_id: user.editor_id,
      delegation_id: delegation&.id
    }
  end

  def self.resolved_user(request)
    request.env[UserResolutionMiddleware::USER_ENV_KEY]
  end
end
