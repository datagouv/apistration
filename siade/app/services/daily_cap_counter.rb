class DailyCapCounter
  TIME_ZONE = 'Europe/Paris'.freeze
  RETENTION = 1.day
  REQUEST_TIMEOUT = 0.05

  def self.today
    Time.current.in_time_zone(TIME_ZONE).to_date
  end

  def self.next_midnight
    (today + 1.day).in_time_zone(TIME_ZONE)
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

  def self.redis_url
    Rails.application.config_for(:cache_redis)[:url]
  end

  def initialize(redis = self.class.request_pool)
    @redis = redis
  end

  def counts(discriminator, scopes, day)
    keys = scopes.map { |scope| counter_key(day, discriminator, scope) }

    scopes.zip(redis { |connection| connection.mget(*keys) }.map(&:to_i)).to_h
  end

  def increment(discriminator, scopes, day)
    redis do |connection|
      connection.pipelined do |pipeline|
        scopes.each do |scope|
          key = counter_key(day, discriminator, scope)
          pipeline.incr(key)
          pipeline.expireat(key, expires_at(day))
        end
      end
    end
  end

  def first_block?(day, discriminator, scope)
    key = [counter_key(day, discriminator, scope), 'blocked'].join(':')

    redis { |connection| connection.set(key, '1', nx: true, exat: expires_at(day)) }
  end

  private

  def redis(&)
    @redis.then(&)
  end

  def counter_key(day, discriminator, scope)
    [Rails.configuration.daily_cap_namespace, day.iso8601, discriminator, scope].join(':')
  end

  def expires_at(day)
    (day + 1.day + RETENTION).in_time_zone(TIME_ZONE).to_i
  end
end
