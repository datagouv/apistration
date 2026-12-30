class DailyCapUsage
  PROVIDER_ERROR_STATUSES = [500, 502, 503, 504].freeze
  PAUSE_AFTER_FAILURE = 30.seconds
  PAUSE_LOCK = Mutex.new

  def self.record(env, status, day)
    return if paused?

    new(env, status, day).record
  rescue StandardError => e
    pause_after(e)
  end

  def self.paused?
    @paused_until.present? && Time.current < @paused_until
  end

  def self.pause_after(error)
    first_failure = PAUSE_LOCK.synchronize do
      next false if paused?

      @paused_until = PAUSE_AFTER_FAILURE.from_now
    end

    warn_paused(error) if first_failure
  end

  def self.warn_paused(error)
    MonitoringService.instance.track_with_added_context(
      'warning',
      'Daily cap measurement paused: counter store failed',
      { error_class: error.class.name, error_message: error.message, paused_for_seconds: PAUSE_AFTER_FAILURE.to_i },
      fingerprint: ['daily_cap_measurement_paused']
    )
  rescue StandardError
    nil
  end

  def self.resume!
    @paused_until = nil
  end

  def initialize(env, status, day, caps: DailyCaps.instance, counter: DailyCapCounter.new)
    @env = env
    @status = status.to_i
    @day = day
    @caps = caps
    @counter = counter
  end

  def record
    return unless countable?

    default_limits = @caps.limits(operation_id)
    counts = @counter.increment(discriminator, default_limits.keys, @day)
    return if crossed(default_limits, counts).empty?

    record_crossings(crossed(@caps.limits(operation_id, exceptions), counts))
  end

  private

  def countable?
    PROVIDER_ERROR_STATUSES.exclude?(@status) &&
      user.present? &&
      operation_id.present? &&
      @caps.endpoint_limit(operation_id).present?
  end

  def record_crossings(crossed)
    return if crossed.empty?

    @counter.record_crossings(@day, discriminator, crossed).each { |scope| log_first_crossing(scope, crossed[scope]) }
  end

  def crossed(limits, counts)
    limits.select { |scope, limit| counts.fetch(scope) > limit }
  end

  def exceptions
    return {} unless DailyCapReport::UUID_FORMAT.match?(discriminator)

    DailyCapException.covering(@day).where(authorization_request_id: discriminator).order(:daily_limit).pluck(:scope, :daily_limit).to_h
  end

  def log_first_crossing(scope, limit)
    Rails.logger.info(
      {
        event: 'daily_cap.would_block',
        day: @day.iso8601,
        discriminator:,
        scope:,
        limit:,
        editor_id: user.editor_id
      }.compact.to_json
    )
  end

  def operation_id
    return @operation_id if defined?(@operation_id)

    controller = @env.fetch('action_dispatch.request.path_parameters', {})[:controller]
    @operation_id = controller && OperationIdResolver.controller_to_operation_id(controller)
  end

  def discriminator
    @discriminator ||= RateLimitingService.new.authorization_request_discriminator(Rack::Request.new(@env))
  end

  def user
    @env[UserResolutionMiddleware::USER_ENV_KEY]
  end
end
