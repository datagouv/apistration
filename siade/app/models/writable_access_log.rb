class WritableAccessLog < AccessLogWriterRecord
  class MissingRowsError < StandardError; end

  self.table_name = 'access_logs'

  def self.insert_capture(capture)
    rows = capture.lines.filter_map { |line| AccessLogRowBuilder.new(JSON.parse(line)).perform }
    raise MissingRowsError, "#{capture.processed_actions} actions processed, #{rows.size} rows built" if rows.size < capture.processed_actions
    return if rows.empty?

    retrying_once_when_not_sent do
      insert_all!(rows, returning: false, record_timestamps: false)
    end
  end

  def self.retrying_once_when_not_sent
    yield
  rescue ActiveRecord::ConnectionNotEstablished
    yield
  end
  private_class_method :retrying_once_when_not_sent
end
