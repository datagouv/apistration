class DailyCapRefusal
  def initialize(env, limit, day)
    @env = env
    @limit = limit
    @reset_at = (day + 1.day).in_time_zone(DailyCapCounter::TIME_ZONE)
  end

  def response
    retry_in = [(@reset_at - Time.current).ceil, 1].max

    [
      429,
      { 'Content-Type' => 'application/json', 'Retry-After' => retry_in.to_s },
      [ErrorsSerializer.new([DailyCapExceededError.new(@limit, @reset_at, retry_in)], format: error_format).to_json]
    ]
  end

  private

  def error_format
    @env['PATH_INFO'].include?('/api/v2/') ? 'flat' : 'json_api'
  end
end
