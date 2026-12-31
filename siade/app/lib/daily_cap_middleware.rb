class DailyCapMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    guard = DailyCapGuard.for(env)
    refusal = guard&.refusal
    return refusal if refusal

    status, headers, body = @app.call(env)
    guard&.record(status)

    [status, headers, body]
  rescue StandardError => e
    guard&.record(ActionDispatch::ExceptionWrapper.status_code_for_exception(e.class.name))

    raise
  end
end
