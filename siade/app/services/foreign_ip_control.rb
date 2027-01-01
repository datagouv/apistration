class ForeignIpControl
  FRENCH_COUNTRY_CODES = Rails.application.config_for(:french_country_codes).freeze
  COUNTRY_ENV_KEY = 'siade.ip_country'.freeze
  REFUSED_ENV_KEY = 'siade.ip_country_refused'.freeze

  def self.mode
    Rails.configuration.foreign_ips[:mode]
  end

  def initialize(request)
    @request = request
  end

  def forbidden?
    return false if mode == 'off'

    env[COUNTRY_ENV_KEY] = country
    env[REFUSED_ENV_KEY] = refused?

    mode == 'enforce' && refused?
  end

  def country
    GeoipDatabase.current.country_code(@request.ip) unless mode == 'off'
  end

  private

  def mode
    self.class.mode
  end

  def env
    @request.env
  end

  def refused?
    foreign? && user.present? && user.refuses_foreign_ips?
  end

  def foreign?
    env[COUNTRY_ENV_KEY].present? && FRENCH_COUNTRY_CODES.exclude?(env[COUNTRY_ENV_KEY])
  end

  def user
    env[UserResolutionMiddleware::USER_ENV_KEY]
  end
end
