class SecurityEvent::LogSubscriber
  LOGSTASH_TYPE = 'admin'.freeze

  def emit(event)
    line = LogStasher.build_logstash_event(
      { type: LOGSTASH_TYPE, request: event[:context][SecurityEvent::REQUEST_CONTEXT_KEY], security_events: [event[:payload]] }.compact,
      ['security_event']
    )

    LogStasher.logger&.<<("#{line.to_json}\n")
  end
end
