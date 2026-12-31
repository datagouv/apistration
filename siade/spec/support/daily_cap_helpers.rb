module DailyCapHelpers
  def self.clear_counters
    redis = Redis.new(url: DailyCapCounter.redis_url)
    keys = redis.keys("#{Rails.configuration.daily_cap_namespace}:*")
    redis.del(*keys) if keys.any?
    DailyCapGuard.resume!
  end

  def clear_daily_cap_counters
    DailyCapHelpers.clear_counters
  end

  def use_small_daily_caps(fiscal_social: 2, api_entreprise_total: 3)
    config = Rails.configuration.daily_caps.to_h.deep_dup
    config[:tiers][:fiscal_social][:limit] = fiscal_social
    config[:totals][:api_entreprise] = api_entreprise_total

    allow(DailyCaps).to receive(:instance).and_return(DailyCaps.new(config))
  end
end

RSpec.configure do |config|
  config.include DailyCapHelpers
  config.before(:suite) { DailyCapHelpers.clear_counters }
end
