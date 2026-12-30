module DailyCapHelpers
  def clear_daily_cap_counters
    redis = DailyCapCounter.report_client
    keys = redis.keys("#{Rails.configuration.daily_cap_namespace}:*")
    redis.del(*keys) if keys.any?
    DailyCapUsage.resume!
  end

  def daily_cap_crossings(day, discriminator)
    DailyCapReport.new(day).rows.select { |row| row[:discriminator] == discriminator }
  end
end

RSpec.configure do |config|
  config.include DailyCapHelpers
end
