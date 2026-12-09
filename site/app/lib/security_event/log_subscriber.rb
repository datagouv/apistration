class SecurityEvent::LogSubscriber
  LOGSTASH_TYPE = 'admin'.freeze
  DEFAULT_OUTCOME = 'success'.freeze

  def emit(event)
    line = LogStasher.build_logstash_event(
      { type: LOGSTASH_TYPE, request: event[:context][SecurityEvent::REQUEST_CONTEXT_KEY], security_events: [with_default_outcome(event[:payload])] }.compact,
      ['security_event']
    )

    LogStasher.logger&.<<("#{line.to_json}\n")
  end

  private

  def with_default_outcome(payload)
    payload.merge(details: { outcome: DEFAULT_OUTCOME, **payload.fetch(:details, {}) })
  end
end
