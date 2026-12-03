require Rails.root.join('lib/security_event_request_context').to_s

Rails.application.config.middleware.insert_after ActionDispatch::ShowExceptions, SecurityEventRequestContext

Rails.application.config.after_initialize do
  Rails.event.subscribe(SecurityEvent::LogSubscriber.new) do |event|
    event[:name] == SecurityEvent::NOTIFICATION_NAME
  end
end
