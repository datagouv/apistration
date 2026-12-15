class AccessLogsWriterMiddleware
  UNLOGGED_CONTROLLERS = %w[ping].freeze

  attr_reader :app

  def initialize(app)
    @app = app
  end

  def call(env)
    return app.call(env) unless AccessLogWriterRecord.enabled?

    AccessLogRecorder.open
    response = app.call(env)
    capture = AccessLogRecorder.close
    return response if unlogged_controller?(env)

    write(capture, env, response)
  end

  private

  def unlogged_controller?(env)
    UNLOGGED_CONTROLLERS.include?(env['action_controller.instance']&.controller_path)
  end

  def write(capture, env, response)
    WritableAccessLog.insert_capture(capture)
    response
  rescue StandardError => e
    response.last.try(:close)
    report(e, env)
    unavailable_response(env)
  end

  def report(error, env)
    Sentry.capture_exception(error)
    Rails.logger.error({ event: 'access_log_insert_failed', request_id: env['action_dispatch.request_id'], error: error.class.name }.to_json)
  end

  def unavailable_response(env)
    error_format = env['PATH_INFO'].include?('/api/v2/') ? 'flat' : 'json_api'

    [
      503,
      { 'content-type' => 'application/json' },
      [ErrorsSerializer.new([AccessLogWriteError.new], format: error_format).to_json]
    ]
  end
end
