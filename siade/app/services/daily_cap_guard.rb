class DailyCapGuard
  PROVIDER_ERROR_STATUSES = [500, 502, 503, 504].freeze
  PAUSE_AFTER_FAILURE = 30.seconds
  PAUSE_LOCK = Mutex.new
  UUID_FORMAT = /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/
  EXCEPTIONS_STATEMENT_TIMEOUT = '100ms'.freeze

  def self.for(env)
    return if paused?

    new(env)
  rescue StandardError => e
    pause_after(e)
    nil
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
      'Daily cap paused after a failure',
      { error_class: error.class.name, error_message: error.message, paused_for_seconds: PAUSE_AFTER_FAILURE.to_i },
      fingerprint: ['daily_cap_paused']
    )
  rescue StandardError
    nil
  end

  def self.resume!
    @paused_until = nil
  end

  def initialize(env, caps: DailyCaps.instance, counter: DailyCapCounter.new)
    @env = env
    @day = DailyCapCounter.today
    @caps = caps
    @counter = counter
  end

  def refusal
    safely do
      next unless capped?

      scope, limit = reached_scope
      next unless scope

      report_first_block(scope, limit)
      DailyCapRefusal.new(@env, limit, @day).response
    end
  end

  def record(status)
    return if PROVIDER_ERROR_STATUSES.include?(status.to_i)

    safely { @counter.increment(discriminator, default_limits.keys, @day) if capped? }
  end

  private

  def safely
    return if self.class.paused?

    yield
  rescue StandardError => e
    self.class.pause_after(e)
    nil
  end

  def capped?
    return @capped if defined?(@capped)

    @capped = user.present? && operation_id.present? && @caps.endpoint_limit(operation_id).present?
  end

  def reached_scope
    counts = @counter.counts(discriminator, default_limits.keys, @day)
    return if reached(default_limits, counts).empty?

    reached(@caps.limits(operation_id, exceptions), counts).first
  end

  def reached(limits, counts)
    limits.select { |scope, limit| counts.fetch(scope) >= limit }
  end

  def default_limits
    @default_limits ||= @caps.limits(operation_id)
  end

  def exceptions
    return {} unless UUID_FORMAT.match?(discriminator)

    ApplicationRecord.within_statement_timeout(EXCEPTIONS_STATEMENT_TIMEOUT) do
      DailyCapException.covering(@day).where(authorization_request_id: discriminator).order(:daily_limit).pluck(:scope, :daily_limit).to_h
    end
  end

  def report_first_block(scope, limit)
    return unless @counter.first_block?(@day, discriminator, scope)

    details = block_details(scope, limit)

    Rails.logger.info(details.merge(event: 'daily_cap.blocked').to_json)
    MonitoringService.instance.track_blocked_call(
      "Call blocked, daily cap of #{limit} reached on #{scope}: #{caller_name}",
      details.merge(endpoint: operation_id),
      fingerprint: ['daily-cap', discriminator, scope]
    )
  end

  def block_details(scope, limit)
    { day: @day.iso8601, discriminator:, scope:, limit:, datapass_id: user.datapass_id, editor_id: user.editor_id }.compact
  end

  def caller_name
    user.datapass_id.present? ? "DataPass #{user.datapass_id}" : discriminator
  end

  def operation_id
    return @operation_id if defined?(@operation_id)

    controller = routed_controller
    @operation_id = controller && OperationIdResolver.controller_to_operation_id(controller)
  end

  def routed_controller
    Rails.application.routes.recognize_path(request.url, method: request.request_method)[:controller]
  rescue ActionController::RoutingError
    nil
  end

  def discriminator
    @discriminator ||= rate_limiting_service.authorization_request_discriminator(request)
  end

  def rate_limiting_service
    @rate_limiting_service ||= RateLimitingService.new
  end

  def request
    @request ||= Rack::Request.new(@env)
  end

  def user
    @env[UserResolutionMiddleware::USER_ENV_KEY]
  end
end
