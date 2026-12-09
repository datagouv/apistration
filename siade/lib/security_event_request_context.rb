class SecurityEventRequestContext
  def initialize(app)
    @app = app
  end

  def call(env)
    request = ActionDispatch::Request.new(env)

    Rails.event.set_context(
      SecurityEvent::REQUEST_CONTEXT_KEY => {
        request_id: request.request_id,
        ip: request.remote_ip,
        method: env['rack.methodoverride.original_method'] || env['REQUEST_METHOD'],
        path: SecurityEvent.filtered_path(request.path),
        domain: request.domain,
        user_agent_raw: request.user_agent
      }
    )

    @app.call(env)
  end
end
