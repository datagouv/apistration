class AccessLogRowBuilder
  HOST = Socket.gethostname[/^[^.]+/]

  COLUMN_MAPPING = {
    '@timestamp' => 'timestamp',
    'action' => 'action',
    'api_version' => 'api_version',
    'method' => 'method',
    'path' => 'path',
    'route' => 'route',
    'controller' => 'controller',
    'duration' => 'duration',
    'status' => 'status',
    'ip' => 'ip',
    'source' => 'source',
    'retriever_cached' => 'cached',
    'parameters' => 'params',
    'request_id' => 'request_id',
    'should_be_stored_in_database' => 'should_be_stored_in_database'
  }.freeze

  USER_ACCESS_MAPPING = {
    'jti' => 'token_id',
    'authorization_request_id' => 'authorization_request_id',
    'token_type' => 'token_type'
  }.freeze

  TEXT_COLUMNS = %w[status duration].freeze

  UUID_FORMAT = /\A\h{8}-?\h{4}-?\h{4}-?\h{4}-?\h{12}\z/

  attr_reader :line

  def initialize(line)
    @line = line
  end

  def perform
    return if security_event_line? || repeated_request_line?

    mapped_columns
      .merge(user_access_columns, 'host' => HOST)
      .then { |row| with_text_columns(row) }
      .then { |row| with_valid_request_id(row) }
  end

  private

  def security_event_line?
    Array(line['tags']).any? { |tag| tag.to_s.include?('security_event') }
  end

  def repeated_request_line?
    line['security_event_index'].to_i.positive?
  end

  def mapped_columns
    COLUMN_MAPPING.to_h { |field, column| [column, line[field]] }
  end

  def user_access_columns
    user_access = line['user_access'] || {}

    USER_ACCESS_MAPPING.to_h { |field, column| [column, user_access[field]] }
  end

  def with_text_columns(row)
    TEXT_COLUMNS.each { |column| row[column] = row[column]&.to_s }
    row
  end

  def with_valid_request_id(row)
    row['request_id'] = nil unless row['request_id'].to_s.match?(UUID_FORMAT)
    row
  end
end
