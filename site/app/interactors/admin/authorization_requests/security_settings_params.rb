module Admin::AuthorizationRequests::SecuritySettingsParams
  def self.keeping(settings, **changes)
    {
      allowed_ips: Array(settings&.allowed_ips).join(' '),
      rate_limit_per_minute: settings&.rate_limit_per_minute,
      accept_same_siren_recipients: settings&.accept_same_siren_recipients ? '1' : '0',
      allow_foreign_ips: settings&.allow_foreign_ips ? '1' : '0'
    }.merge(changes)
  end
end
