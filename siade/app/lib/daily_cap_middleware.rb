class DailyCapMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    day = DailyCapCounter.today
    status, headers, body = @app.call(env)

    DailyCapUsage.record(env, status, day)

    [status, headers, body]
  rescue StandardError => e
    DailyCapUsage.record(env, ActionDispatch::ExceptionWrapper.status_code_for_exception(e.class.name), day) if day

    raise
  end
end
