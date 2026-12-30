class DailyCapCounter
  TIME_ZONE = 'Europe/Paris'.freeze
  RETENTION = 35.days
  REQUEST_TIMEOUT = 0.05

  def self.today
    Time.current.in_time_zone(TIME_ZONE).to_date
  end

  def self.request_pool
    @request_pool ||= ConnectionPool.new(size: Integer(ENV.fetch('RAILS_MAX_THREADS', 5)), timeout: REQUEST_TIMEOUT) do
      Redis.new(
        url: redis_url,
        connect_timeout: REQUEST_TIMEOUT,
        read_timeout: REQUEST_TIMEOUT,
        write_timeout: REQUEST_TIMEOUT,
        reconnect_attempts: 0
      )
    end
  end

  def self.report_client
    Redis.new(url: redis_url)
  end

  def self.redis_url
    Rails.application.config_for(:cache_redis)[:url]
  end

  def initialize(redis = self.class.request_pool)
    @redis = redis
  end

  def increment(discriminator, scopes, day)
    keys = scopes.map { |scope| counter_key(day, discriminator, scope) }

    counts = redis do |connection|
      connection.pipelined do |pipeline|
        keys.each do |key|
          pipeline.incr(key)
          pipeline.expireat(key, expires_at(day))
        end
      end
    end

    scopes.zip(counts.each_slice(2).map(&:first)).to_h
  end

  def record_crossings(day, discriminator, limits)
    key = crossings_key(day)

    replies = redis do |connection|
      connection.pipelined do |pipeline|
        limits.each { |scope, limit| pipeline.hset(key, crossing_field(discriminator, scope), limit) }
        pipeline.expireat(key, expires_at(day))
      end
    end

    limits.keys.zip(replies).filter_map { |scope, added| scope if added.positive? }
  end

  def crossings(day)
    crossed = redis { |connection| connection.hgetall(crossings_key(day)) }
    return [] if crossed.empty?

    crossed.keys.zip(counts_of(day, crossed.keys)).map do |field, count|
      discriminator, scope = field.split('|', 2)

      { discriminator:, scope:, limit: crossed[field].to_i, count: count&.to_i }
    end
  end

  private

  def redis(&)
    @redis.then(&)
  end

  def counts_of(day, fields)
    keys = fields.map { |field| counter_key(day, *field.split('|', 2)) }

    redis { |connection| connection.mget(*keys) }
  end

  def counter_key(day, discriminator, scope)
    [key_prefix(day), discriminator, scope].join(':')
  end

  def crossings_key(day)
    [key_prefix(day), 'crossings'].join(':')
  end

  def crossing_field(discriminator, scope)
    [discriminator, scope].join('|')
  end

  def key_prefix(day)
    [Rails.configuration.daily_cap_namespace, day.iso8601].join(':')
  end

  def expires_at(day)
    (day + 1.day + RETENTION).in_time_zone(TIME_ZONE).to_i
  end
end
