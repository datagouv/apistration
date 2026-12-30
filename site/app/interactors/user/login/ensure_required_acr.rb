class User::Login::EnsureRequiredAcr < ApplicationInteractor
  REQUIRED_ACR_VALUES = OmniAuth::Strategies::Proconnect::REQUIRED_ACR_VALUES
  MFA_ACR_VALUES = ['eidas0-mfa', *REQUIRED_ACR_VALUES].freeze

  def call
    context.acr = acr
    context.mfa = MFA_ACR_VALUES.include?(acr)
    return if REQUIRED_ACR_VALUES.include?(acr)

    track_insufficient_acr
    context.fail!(message: 'mfa_missing')
  end

  private

  def track_insufficient_acr
    MonitoringService.instance.track(
      'OAuth security: Insufficient ACR',
      level: 'error',
      context: {
        provider: context.provider,
        acr:
      }
    )
  end

  def acr
    context.omniauth_auth.extra&.acr
  end
end
