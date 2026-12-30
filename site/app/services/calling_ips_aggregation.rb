class CallingIpsAggregation
  LATE_LOGS_DAYS = 2
  STATEMENT_TIMEOUT = '10min'.freeze
  INSERT_DAY = <<~SQL.squish.freeze
    INSERT INTO calling_ips (authorization_request_id, day, ip, calls_count)
    SELECT access_logs.authorization_request_id, :day, COALESCE(access_logs.ip, ''), count(*)
    FROM access_logs
    JOIN authorization_requests ON authorization_requests.id = access_logs.authorization_request_id
    WHERE access_logs.timestamp >= :from AND access_logs.timestamp < :until
    GROUP BY 1, 3
  SQL
  LOCATE_IPS = 'UPDATE calling_ips SET country_code = :country_code WHERE country_code IS NULL AND ip IN (:ips)'.freeze

  def call
    days_to_aggregate.each { |day| aggregate(day) }
    CallingIp.where(day: ...CallingIp.window.begin).delete_all
    locate_unknown_ips
  end

  private

  def days_to_aggregate
    days = CallingIp.window.to_a.reverse

    days.first(LATE_LOGS_DAYS) | (days - CallingIp.distinct.pluck(:day))
  end

  def aggregate(day)
    CallingIp.transaction do
      execute("SET LOCAL statement_timeout = '#{STATEMENT_TIMEOUT}'")
      CallingIp.where(day:).delete_all
      execute(INSERT_DAY, day:, from: day.beginning_of_day, until: day.next_day.beginning_of_day)
    end
  end

  def locate_unknown_ips
    countries = GeoipCountries.load
    return if countries.nil?

    CallingIp.where(country_code: nil).distinct.pluck(:ip).group_by { |ip| countries.code_for(ip) }.except(nil).each do |country_code, ips|
      execute(LOCATE_IPS, country_code:, ips:)
    end
  end

  def execute(sql, **binds)
    CallingIp.connection.execute(CallingIp.sanitize_sql_array([sql, binds]))
  end
end
