class DailyCapMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    guard = DailyCapGuard.new(env)
    limit = guard.reached_limit
    return DailyCapRefusal.new(env, limit).response if limit

    status, headers, body = @app.call(env)
    guard.record(status)

    [status, headers, body]
  rescue StandardError => e
    guard&.record(ActionDispatch::ExceptionWrapper.status_code_for_exception(e.class.name))

    raise
  end
end
