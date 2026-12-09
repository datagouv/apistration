module SecurityEventRequestLine
  def process_action(event)
    LogStasher.store[:user] = SecurityEvent.request_actor
    super
  ensure
    LogStasher.store.delete(:user)
  end
end
