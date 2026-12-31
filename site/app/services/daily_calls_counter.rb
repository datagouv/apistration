class DailyCallsCounter
  STATEMENT_TIMEOUT = '10min'.freeze
  UNAUTHORIZED_STATUS = '401'.freeze
  MAPPED_IPV4_PREFIX = '^::ffff:(?=[0-9]+[.])'.freeze
  INSERT_DAY = <<~SQL.squish.freeze
    INSERT INTO daily_call_counts (authorization_request_id, token_id, day, ip, calls_count)
    SELECT access_logs.authorization_request_id, access_logs.token_id, :day, COALESCE(regexp_replace(access_logs.ip, :mapped_ipv4_prefix, '', 'i'), ''), count(*)
    FROM access_logs
    JOIN authorization_requests ON authorization_requests.id = access_logs.authorization_request_id
    LEFT JOIN tokens ON tokens.id = access_logs.token_id
    LEFT JOIN editor_tokens ON editor_tokens.id = access_logs.token_id
    WHERE access_logs.timestamp >= :from AND access_logs.timestamp < :until
      AND (access_logs.status = :unauthorized_status AND to_timestamp(COALESCE(tokens.exp, editor_tokens.exp)) <= access_logs.timestamp) IS NOT TRUE
    GROUP BY 1, 2, 4
  SQL
  LOCATE_IPS = 'UPDATE daily_call_counts SET country_code = :country_code WHERE country_code IS NULL AND ip IN (:ips)'.freeze

  def call
    failures = CountedDay.left_to_count.filter_map { |day| failure_of(day) }
    [DailyCallCount, CountedDay].each { |counts| counts.where(day: ...DailyCallCount.window.begin).delete_all }
    locate_unknown_ips
    raise failures.first if failures.any?
  end

  private

  def failure_of(day)
    count(day)
    nil
  rescue ActiveRecord::StatementInvalid => e
    e
  end

  def count(day)
    DailyCallCount.transaction do
      execute("SET LOCAL statement_timeout = '#{STATEMENT_TIMEOUT}'")
      DailyCallCount.where(day:).delete_all
      execute(INSERT_DAY, day:, mapped_ipv4_prefix: MAPPED_IPV4_PREFIX, unauthorized_status: UNAUTHORIZED_STATUS, from: day.beginning_of_day, until: day.next_day.beginning_of_day)
      CountedDay.record(day)
    end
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
