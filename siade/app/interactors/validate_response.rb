class ValidateResponse < ApplicationInteractor
  include ResourceHelpers

  class_attribute :response_schema, instance_writer: false

  def self.expects_response_schema(name)
    self.response_schema = name
  end

  def self.inherited(klass)
    klass.class_eval do
      before do
        context.errors ||= []
        context.cacheable = false
      end

      around do |interactor|
        interactor.call unless use_mocked_data?
      end

      after do
        mark_payload_as_cacheable_on_success!
        track_response_schema_violations
      end
    end
  end

  def call
    fail NotImplementedError
  end

  protected

  def build_error(error_klass, message = nil)
    error_klass.new(context.provider_name, message)
  end

  def fail_with_error!(error)
    context.errors << error
    context.fail!
  end

  def internal_server_error!(message = nil)
    fail_with_error!(build_error(::ProviderInternalServerError, message))
  end

  def temporary_error!(message = nil)
    fail_with_error!(build_error(::ProviderTemporaryError, message))
  end

  def unknown_provider_response!(message = nil)
    error = build_error(::ProviderUnknownError, message)

    add_monitoring_private_context(error)

    fail_with_error!(error)
  end

  def add_monitoring_private_context(error)
    error.add_to_monitoring_private_context({
      http_response_code: context.response.code,
      http_response_body: monitored_response_body,
      http_response_headers: context.response.to_hash
    })

    return unless api_particulier?

    error.add_to_monitoring_private_context({
      encrypted_params: encrypt_params
    })
  end

  def monitored_response_body
    return context.response.body unless api_particulier?

    MonitoringService.instance.encrypt_for_tracking(context.response.body)
  end

  def encrypt_params
    MonitoringService.instance.encrypt_for_tracking(context.params.to_json)
  end

  def api_particulier?
    context.operation_id&.include?('api_particulier')
  end

  def provider_in_maintenance!
    context.errors << MaintenanceError.new(context.provider_name)
    context.fail!
  end

  def provider_unavailable!
    context.errors << ProviderUnavailable.new(context.provider_name)
    context.fail!
  end

  def rate_limited!
    fail_with_error!(build_error(ProviderRateLimitingError))
  end

  def provider_internal_error!
    context.errors << ProviderInternalServerError.new(context.provider_name)
    context.fail!
  end

  def unprocessable_entity!(reason, message = nil, meta: {})
    fail_with_error!(::ProviderUnprocessableEntityError.new(context.provider_name, reason, message).add_meta(meta))
  end

  def resource_not_found!(resource = nil)
    message = not_found_message(resource)

    fail_with_error!(build_error(::NotFoundError, message))
  end

  def make_payload_cacheable!
    context.cacheable = true
  end

  def mark_payload_as_cacheable_on_success!
    make_payload_cacheable!
  end

  def track_response_schema_violations
    return if response_schema.nil?

    ProviderResponseSchema.new(response_schema).violations(json_body).each do |violation|
      track_response_schema_violation(violation)
    end
  rescue StandardError => e
    track_response_schema_not_checked(e)
  end

  def track_response_schema_not_checked(error)
    MonitoringService.instance.track_once_a_day(['provider-response-schema-not-checked', response_schema, error.class.name]) do |monitoring|
      monitoring.track('error', "[#{context.provider_name}] Response schema #{response_schema} not checked (#{error.class.name})")
    end
  end

  def track_response_schema_violation(violation)
    fingerprint = ['provider-response-schema', response_schema, violation.path, violation.rule]

    MonitoringService.instance.track_once_a_day(fingerprint) do |monitoring|
      monitoring.track(
        'warning',
        "[#{context.provider_name}] Response does not match schema #{response_schema}: #{violation.rule} at #{violation.path}",
        fingerprint:
      )
    end
  end

  def not_found_message(resource)
    identifiant = case resource
                  when :siret
                    'Le siret'
                  when :siren
                    'Le siren'
                  when :siret_or_rna
                    "Le siret ou l'identifiant RNA"
                  when :siren_or_rna
                    "Le siren ou l'identifiant RNA"
                  when :siret_or_siren
                    'Le siret ou le siren'
                  else
                    "L'identifiant"
                  end

    "#{identifiant} indiqué n'existe pas, n'est pas connu ou ne comporte aucune information pour cet appel."
  end
end
