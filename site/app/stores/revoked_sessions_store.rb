class RevokedSessionsStore
  CACHE_NAMESPACE = 'admin_revoked_sessions'.freeze

  def self.add(session_id, expires_in:)
    return unless session_id
    return if Rails.cache.write(session_id.private_id, true, namespace: CACHE_NAMESPACE, expires_in:)

    MonitoringService.instance.track('Sign out not recorded in the cache', level: 'error')
  end

  def self.include?(session_id)
    session_id.present? && Rails.cache.exist?(session_id.private_id, namespace: CACHE_NAMESPACE)
  end
end
