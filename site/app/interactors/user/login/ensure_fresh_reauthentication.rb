class User::Login::EnsureFreshReauthentication < ApplicationInteractor
  CLOCK_SKEW = 1.minute

  def call
    context.auth_time = context.omniauth_auth.extra&.auth_time&.to_i
    return if requested_at.nil? || fresh?

    track_stale_reauthentication
    context.fail!(message: 'stale_authentication')
  end

  private

  def fresh?
    context.auth_time.to_i >= requested_at - CLOCK_SKEW.to_i
  end

  def requested_at
    context.omniauth_auth.extra&.reauthentication_requested_at
  end

  def track_stale_reauthentication
    MonitoringService.instance.track(
      'OAuth security: Stale reauthentication',
      level: 'error',
      context: {
        provider: context.provider,
        auth_time: context.auth_time,
        requested_at:
      }
    )
  end
end
