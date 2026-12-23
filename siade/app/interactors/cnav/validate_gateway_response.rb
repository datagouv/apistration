class CNAV::ValidateGatewayResponse < ValidateResponse
  GATEWAY_INPUT_CONTROL_ERROR_CODES = [40_003, 40_011, 40_013, 40_014, 40_015, 40_016, 40_019, 40_031].freeze

  FAMILY_PROVIDER_FAILURE_ERROR_CODES = [40_000, 40_024].freeze

  INTERNAL_SERVER_ERROR_FALLBACK_CODE = 'http_500'.freeze
  GATEWAY_CONNECTION_RESET_CODE = 'http_500_connection_reset'.freeze
  GATEWAY_EXCEPTION_CODE = 'http_500_gateway_exception'.freeze
  GATEWAY_BAD_REQUEST_CODE = 'http_400_gateway_exception'.freeze

  raises ProviderUnprocessableEntityError, reason: :rejected_civility

  def call
    resource_not_found! if http_not_found?
    bad_request_error! if http_bad_request?
    handle_http_too_many_requests! if http_too_many_requests?
    handle_internal_server_error! if http_internal_error?
    unknown_provider_response! unless valid_http_response?
    unknown_provider_response! unless valid_indicateur?
  end

  protected

  def resource_not_found!
    fail NotImplementedError
  end

  def fail_with_error!(error)
    error.unexposed_provider_error_code = not_found_error_code if http_not_found?

    super
  end

  def not_found_error_code
    valid_json? ? error_code_from_body : 'unparseable'
  end

  def handle_http_too_many_requests!
    fail_with_error!(build_error(ProviderRateLimitingError))
  end

  def bad_request_error!
    track_bad_request!

    return unknown_provider_response! unless valid_json?
    return unknown_provider_response! if error_code_from_body.blank?
    return family_provider_failure! if family_provider_failure?

    rejected_civility!
  end

  def family_provider_failure?
    FAMILY_PROVIDER_FAILURE_ERROR_CODES.include?(error_code_from_body.to_i)
  end

  def family_provider_failure!
    provider_internal_server_error!(provider_error_meta)
  end

  def provider_internal_server_error!(meta)
    fail_with_error!(build_error(::ProviderInternalServerError).add_meta(meta))
  end

  def rejected_civility!
    unprocessable_entity!(:rejected_civility, meta: provider_error_meta)
  end

  def provider_error_meta
    {
      provider_error_code: error_code_from_body,
      provider_error_message: error_message_from_body
    }
  end

  def error_code_from_body
    json_body['errorCode']
  rescue JSON::ParserError
    'unparseable'
  end

  def regime
    CNAV::RetrieverOrganizer::REGIME_CODE_LABEL[response.header['X-APISECU-FD']] if response.header['X-APISECU-FD'].present?
  end

  def handle_internal_server_error!
    tag_provider_error!

    MonitoringService.instance.track_with_added_context(
      'warning',
      "[#{context.provider_name}] Internal server error (#{internal_server_error_meta[:provider_error_code]})",
      provider_error_context,
      fingerprint: ['cnav-internal-server-error', context.dss_prestation_name.to_s, error_code_from_body.to_s]
    )

    provider_internal_server_error!(internal_server_error_meta)
  end

  def internal_server_error_meta
    { provider_error_code: json_body['errorCode'].presence || gateway_error_code }
  rescue JSON::ParserError
    { provider_error_code: INTERNAL_SERVER_ERROR_FALLBACK_CODE }
  end

  def gateway_error_code
    gateway_exception = json_body['Exception'].to_s

    return INTERNAL_SERVER_ERROR_FALLBACK_CODE if gateway_exception.blank?
    return GATEWAY_CONNECTION_RESET_CODE if gateway_exception.include?('Connection reset')

    GATEWAY_EXCEPTION_CODE
  end

  private

  def valid_http_response?
    http_ok? && valid_json?
  end

  def valid_indicateur?
    return true if valid_indicateurs.nil?

    valid_indicateurs.include?(json_body['indicateur'])
  end

  def valid_indicateurs
    nil
  end

  def track_bad_request!
    tag_provider_error!

    MonitoringService.instance.track_with_added_context(
      bad_request_tracking_level,
      "[#{context.provider_name}] Bad request (#{bad_request_error_code})",
      provider_error_context,
      fingerprint: ['cnav-bad-request', bad_request_error_code.to_s]
    )
  end

  def bad_request_error_code
    error_code_from_body.presence || GATEWAY_BAD_REQUEST_CODE
  end

  def provider_error_context
    {
      http_response_code: context.response.code,
      http_response_body: MonitoringService.instance.encrypt_for_tracking(context.response.body),
      regime:,
      params_shape: CNAV::IdentityParamsShape.new(context.params).to_h,
      encrypted_params: encrypt_params
    }
  end

  def bad_request_tracking_level
    bad_request_tracking_levels.fetch(error_code_from_body.to_i, 'error')
  end

  def bad_request_tracking_levels
    GATEWAY_INPUT_CONTROL_ERROR_CODES.index_with('info')
      .merge(FAMILY_PROVIDER_FAILURE_ERROR_CODES.index_with('warning'))
  end

  def tag_provider_error!
    MonitoringService.instance.set_tags(**provider_error_tags)
  end

  def provider_error_tags
    {
      cnav_error_code: error_code_from_body.to_s,
      regime:,
      recipient: context.recipient
    }.compact
  end

  def error_message_from_body
    json_body['error']
  rescue JSON::ParserError
    'unparseable'
  end

  def error_code_number
    Integer(json_body['errorCode'].to_s, exception: false)
  end
end
