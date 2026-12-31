class DailyCallsCounter
  STATEMENT_TIMEOUT = '10min'.freeze
  EXPIRED_TOKEN_STATUS = '401'.freeze
  MAPPED_IPV4_PREFIX = '^::ffff:(?=[0-9]+[.])'.freeze
  INSERT_DAY = <<~SQL.squish.freeze
    INSERT INTO daily_call_counts (authorization_request_id, token_id, day, ip, calls_count)
    SELECT access_logs.authorization_request_id, access_logs.token_id, :day, COALESCE(regexp_replace(access_logs.ip, :mapped_ipv4_prefix, '', 'i'), ''), count(*)
    FROM access_logs
    JOIN authorization_requests ON authorization_requests.id = access_logs.authorization_request_id
    WHERE access_logs.timestamp >= :from AND access_logs.timestamp < :until AND access_logs.status IS DISTINCT FROM :expired_token_status
    GROUP BY 1, 2, 4
  SQL
  LOCATE_IPS = 'UPDATE daily_call_counts SET country_code = :country_code WHERE country_code IS NULL AND ip IN (:ips)'.freeze

  def call
    report_failed(CountedDay.left_to_count.reject { |day| count(day) })
    [DailyCallCount, CountedDay].each { |counts| counts.where(day: ...DailyCallCount.window.begin).delete_all }
    locate_unknown_ips
  end

  private

  def count(day)
    DailyCallCount.transaction do
      execute("SET LOCAL statement_timeout = '#{STATEMENT_TIMEOUT}'")
      DailyCallCount.where(day:).delete_all
      execute(INSERT_DAY, day:, mapped_ipv4_prefix: MAPPED_IPV4_PREFIX, expired_token_status: EXPIRED_TOKEN_STATUS, from: day.beginning_of_day, until: day.next_day.beginning_of_day)
      CountedDay.record(day)
    end
  rescue ActiveRecord::StatementInvalid
    false
  end

  def report_failed(days)
    return if days.empty?

    MonitoringService.instance.track('Daily calls not counted', level: :error, context: { days: days.map(&:iso8601) })
  end

  def locate_unknown_ips
    countries = GeoipCountries.load
    return MonitoringService.instance.track('GeoLite2 country database missing', level: :error) if countries.nil?

    DailyCallCount.where(country_code: nil).distinct.pluck(:ip).group_by { |ip| countries.code_for(ip) }.except(nil).each do |country_code, ips|
      execute(LOCATE_IPS, country_code:, ips:)
    end
  end

  def execute(sql, **binds)
    DailyCallCount.connection.execute(DailyCallCount.sanitize_sql_array([sql, binds]))
  end
end
