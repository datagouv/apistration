require_relative '../../app/lib/access_logs_writer_middleware'

Rails.application.config.middleware.insert_before ActionDispatch::ShowExceptions, AccessLogsWriterMiddleware

Rails.application.config.after_initialize do
  LogStasher.logger = AccessLogRecorder.new(LogStasher.logger) if LogStasher.logger

  ActiveSupport::Notifications.subscribe('process_action.action_controller') do
    AccessLogRecorder.count_processed_action
  end
end
