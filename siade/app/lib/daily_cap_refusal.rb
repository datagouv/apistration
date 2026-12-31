class DailyCapRefusal
  def initialize(env, limit)
    @env = env
    @limit = limit
    @reset_at = DailyCapCounter.next_midnight
  end

  def response
    [
      429,
      {
        'Content-Type' => 'application/json',
        'Retry-After' => [(@reset_at - Time.current).ceil, 1].max.to_s
      },
      [ErrorsSerializer.new([DailyCapExceededError.new(@limit, @reset_at)], format: error_format).to_json]
    ]
  end

  private

  def error_format
    @env['PATH_INFO'].include?('/api/v2/') ? 'flat' : 'json_api'
  end
end
