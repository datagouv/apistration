class AccessLogRecorder < SimpleDelegator
  CAPTURE_KEY = :access_log_capture

  Capture = Struct.new(:lines, :processed_actions)

  def self.open
    RequestStore.store[CAPTURE_KEY] = Capture.new([], 0)
  end

  def self.close
    RequestStore.store.delete(CAPTURE_KEY) || Capture.new([], 0)
  end

  def self.count_processed_action
    capture = RequestStore.store[CAPTURE_KEY]
    capture.processed_actions += 1 if capture
  end

  def <<(line)
    __getobj__ << line
    RequestStore.store[CAPTURE_KEY]&.lines&.push(line)
  end
end
