require Rails.root.join('lib/security_event_request_context').to_s
require Rails.root.join('lib/security_event_request_line').to_s

Rails.application.config.middleware.insert_after ActionDispatch::ShowExceptions, SecurityEventRequestContext

LogStasher::ActiveSupport::LogSubscriber.prepend(SecurityEventRequestLine)

Rails.application.config.after_initialize do
  [SecurityEvent::LogSubscriber, SecurityEvent::TelexSubscriber].each do |subscriber|
    Rails.event.subscribe(subscriber.new) do |event|
      event[:name] == SecurityEvent::NOTIFICATION_NAME
    end
  end

  if LogStasher.enabled
    ActiveSupport::Notifications.subscribe('start_processing.action_controller') do
      SecurityEvent::LogSubscriber.open_request_line
    end
  end
end
