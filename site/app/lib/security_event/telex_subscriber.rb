class SecurityEvent::TelexSubscriber
  def emit(event)
    TelexEntry.record(event[:payload], namespace: event[:context][SecurityEvent::NAMESPACE_CONTEXT_KEY])
  rescue StandardError => e
    Sentry.capture_exception(e)
  end
end
