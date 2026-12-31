class Admin::VersionUsageQuery
  STATEMENT_TIMEOUT = '2min'.freeze
  REFUSED_STATUSES = %w[401 403].freeze

  FRANCE_CONNECT_CLIENT_ID = "access_logs.params->'france_connect_client'->>'id'".freeze
  FRANCE_CONNECT_CLIENT_NAME = "MAX(access_logs.params->'france_connect_client'->>'name')".freeze
  CALLER_COLUMNS = [
    'access_logs.authorization_request_id',
    "CASE WHEN access_logs.authorization_request_id IS NULL THEN #{FRANCE_CONNECT_CLIENT_ID} END",
    'editor_tokens.editor_id',
    'access_logs.controller',
    'access_logs.api_version'
  ].freeze

  Row = Data.define(:authorization_request_id, :france_connect_client_id, :editor_id, :controller, :api_version, :france_connect_client_name, :total, :last_call_at)

  def initialize(versions, period)
    @versions = versions
    @period = period
  end

  def rows
    AccessLog.with_statement_timeout(STATEMENT_TIMEOUT) do
      calls
        .group(*CALLER_COLUMNS.map { |column| Arel.sql(column) })
        .pluck(*[*CALLER_COLUMNS, FRANCE_CONNECT_CLIENT_NAME, 'COUNT(*)', 'MAX(access_logs.timestamp)'].map { |column| Arel.sql(column) })
        .map { |values| Row.new(*values) }
    end
  end

  private

  def calls
    AccessLog
      .joins('LEFT JOIN editor_tokens ON editor_tokens.id = access_logs.token_id')
      .where(timestamp: @period, controller: @versions.all.flat_map(&:controllers).uniq, api_version: @versions.all.map(&:name).uniq)
      .where("access_logs.authorization_request_id IS NOT NULL OR #{FRANCE_CONNECT_CLIENT_ID} IS NOT NULL")
      .where("COALESCE(access_logs.status, '') NOT IN (?)", REFUSED_STATUSES)
  end
end
