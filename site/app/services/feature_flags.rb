class FeatureFlags
  def self.token_reveal?
    config.fetch(:token_reveal)
  end

  def self.config
    @config ||= Rails.application.config_for(:feature_flags)
  end
  private_class_method :config
end
