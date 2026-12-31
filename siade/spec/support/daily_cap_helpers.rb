module DailyCapHelpers
  def clear_daily_cap_counters
    redis = Redis.new(url: DailyCapCounter.redis_url)
    keys = redis.keys("#{Rails.configuration.daily_cap_namespace}:*")
    redis.del(*keys) if keys.any?
    DailyCapGuard.resume!
  end
end

RSpec.configure do |config|
  config.include DailyCapHelpers
end
