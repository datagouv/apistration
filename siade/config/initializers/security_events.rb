require_relative '../../lib/security_event_request_context'
require_relative '../../lib/security_event_request_line'

Rails.application.config.middleware.insert_after ActionDispatch::ShowExceptions, SecurityEventRequestContext

LogStasher::ActiveSupport::LogSubscriber.prepend(SecurityEventRequestLine)

Rails.application.config.after_initialize do
  Rails.event.subscribe(SecurityEvent::LogSubscriber.new) do |event|
    event[:name] == SecurityEvent::NOTIFICATION_NAME
  end

  if LogStasher.enabled?
    ActiveSupport::Notifications.subscribe('start_processing.action_controller') do
      SecurityEvent::LogSubscriber.open_request_line
    end
  end
end
