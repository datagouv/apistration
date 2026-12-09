class SecurityEvent::LogSubscriber
  LOGSTASH_TYPE = 'admin'.freeze
  DEFAULT_OUTCOME = 'success'.freeze
  REQUEST_LINE_EVENTS_KEY = :security_events_of_request_line
  REQUEST_FIELDS = %i[method path format controller action status request_id ip route user_agent_raw parameters user].freeze

  class << self
    def open_request_line
      RequestStore.store[REQUEST_LINE_EVENTS_KEY] = []
    end

    def close_request_line
      RequestStore.store.delete(REQUEST_LINE_EVENTS_KEY) || []
    end

    def event_fields(payload, index)
      { security_event_index: index, security_events: [with_default_outcome(payload)] }
    end

    private

    def with_default_outcome(payload)
      payload.merge(details: { outcome: DEFAULT_OUTCOME, **payload.fetch(:details, {}) })
    end
  end

  def emit(event)
    request_line_events = RequestStore.store[REQUEST_LINE_EVENTS_KEY]

    if request_line_events.nil?
      write_dedicated_line(event)
    else
      request_line_events << event[:payload]
    end
  end

  private

  def write_dedicated_line(event)
    request_fields = REQUEST_FIELDS.index_with(nil).merge(event[:context].fetch(SecurityEvent::REQUEST_CONTEXT_KEY, {}), { user: event[:context][:security_event_actor] })
    line = LogStasher.build_logstash_event(
      { type: LOGSTASH_TYPE, **request_fields, **self.class.event_fields(event[:payload], 0) },
      ['security_event']
    )

    LogStasher.logger&.<<("#{line.to_json}\n")
  end
end
