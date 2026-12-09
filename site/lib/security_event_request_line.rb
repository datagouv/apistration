module SecurityEventRequestLine
  PER_LINE_FIELDS = %i[user security_event_index security_events].freeze

  def process_action(event)
    LogStasher.store[:user] = SecurityEvent.request_actor
    location = Thread.current[:logstasher_location]
    security_events = SecurityEvent::LogSubscriber.close_request_line
    return super if security_events.empty?

    security_events.each_with_index do |payload, index|
      Thread.current[:logstasher_location] = location
      LogStasher.store.merge!(SecurityEvent::LogSubscriber.event_fields(payload, index))
      super
    end
  ensure
    LogStasher.store.except!(*PER_LINE_FIELDS)
  end
end
