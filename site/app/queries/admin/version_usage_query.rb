class Admin::VersionUsageQuery
  STATEMENT_TIMEOUT = '2min'.freeze
  REFUSED_STATUSES = %w[401 403].freeze

  Row = Data.define(:authorization_request_id, :controller, :api_version, :total, :last_call_at)

  def initialize(versions, period)
    @versions = versions
    @period = period
  end

  def rows
    AccessLog.with_statement_timeout(STATEMENT_TIMEOUT) do
      calls
        .group(:authorization_request_id, :controller, :api_version)
        .pluck(:authorization_request_id, :controller, :api_version, Arel.sql('COUNT(*)'), Arel.sql('MAX(timestamp)'))
        .map { |values| Row.new(*values) }
    end
  end

  private

  def calls
    AccessLog
      .where(timestamp: @period, controller: @versions.all.flat_map(&:controllers).uniq, api_version: @versions.all.map(&:name).uniq)
      .where.not(authorization_request_id: nil)
      .where("COALESCE(status, '') NOT IN (?)", REFUSED_STATUSES)
  end
end
