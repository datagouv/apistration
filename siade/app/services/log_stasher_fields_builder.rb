class LogStasherFieldsBuilder
  attr_reader :controller, :fields

  CONTROLLER_NOT_TO_STORE_IN_DATABASE = %w[
    api_entreprise/inpi_proxy
    api_entreprise/siaf_associations_proxy
    api_entreprise/siaf_fondations_proxy
    api_entreprise/ping_providers
    api_particulier/france_connect_jwks
    api_particulier/introspect
    api_particulier/ping_providers
    errors
    ping
    uptime
  ].freeze

  SIRET_FORMAT = /\A\d{14}\z/

  delegate :bearer_token_from_headers,
    :request,
    :cached_retriever,
    :params,
    :token,
    to: :controller

  def initialize(controller, fields)
    @controller = controller
    @fields = fields
  end

  def perform
    add_credential_fields

    if mcp?
      handle_mcp
    else
      handle_api
    end
  end

  private

  def mcp?
    controller.controller_name == 'mcp'
  end

  def handle_mcp
    if mcp_tool_calling?
      fields[:route] = mcp_params.dig(:params, :name)
      fields[:parameters] = mcp_params.dig(:params, :arguments)
    else
      fields[:should_be_stored_in_database] = false
    end
  end

  def handle_api
    add_api_version if api_entreprise? || api_particulier?
    add_should_be_stored_in_database_flag

    api_entreprise_fields if api_entreprise?

    return unless api_particulier?

    api_particulier_fields
  end

  def add_api_version
    fields[:api_version] = if api_namespace == 'v3_and_more'
                             "v#{params[:api_version]}"
                           else
                             api_namespace
                           end
  end

  def add_should_be_stored_in_database_flag
    fields[:should_be_stored_in_database] = should_be_stored_in_database?
  end

  def add_credential_fields
    fields.merge!({ recipient:, **credential_fields }.compact)
  end

  def recipient
    params[:recipient] if params[:recipient].to_s.match?(SIRET_FORMAT)
  end

  def credential_fields
    user = request.env[UserResolutionMiddleware::USER_ENV_KEY]
    return {} if user.nil?

    {
      editor_id: user.editor_id,
      delegation_id: request.env[UserResolutionMiddleware::DELEGATION_ENV_KEY]&.id,
      ip_restricted: user.ip_restricted?,
      ip_country: request.env[ForeignIpControl::COUNTRY_ENV_KEY],
      ip_country_refused: request.env[ForeignIpControl::REFUSED_ENV_KEY]
    }
  end

  def should_be_stored_in_database?
    CONTROLLER_NOT_TO_STORE_IN_DATABASE.exclude?(controller_name)
  end

  def api_entreprise_fields
    fields[:api] = 'entreprise'

    begin
      fields[:retriever_cached] = cached_retriever.present? if api_namespace == 'v2'
    rescue NameError
      fields[:retriever_cached] = false
    end
  end

  def api_particulier_fields
    fields[:api] = 'particulier'
    fields[:parameters] = filtered_params

    add_hashed_params_for_logging
    add_france_connect_attributes_for_logging

    fields.delete(:parameters) if fields[:parameters].blank?
  end

  def controller_name
    @controller_name ||= request.params['controller']
  end

  def api_namespace
    @api_namespace ||= controller_name.split('/')[1]
  end

  def api_entreprise?
    controller_name =~ %r{\Aapi_entreprise/}
  end

  def api_particulier?
    controller_name =~ %r{\Aapi_particulier/}
  end

  def filtered_params
    @filtered_params ||= request.filtered_parameters.except('controller', 'action')
  end

  def add_hashed_params_for_logging
    return if request.params.except(:controller, :action).blank?

    add_param_field(:hashed_params, hashed_for_logs(request.params.except(:controller, :action).to_json))
  end

  def add_france_connect_attributes_for_logging
    return unless from_france_connect?

    add_param_field(:hashed_params, hashed_for_logs(extract_france_connect_params))
    add_param_field(:france_connect_client, extract_france_connect_client_infos_from_organizer)
  end

  def from_france_connect?
    france_connectable? &&
      controller.france_connect_organizer.success? &&
      controller.france_connect_organizer.mocked_data.blank?
  end

  def france_connectable?
    controller.class.include?(APIParticulier::FranceConnectable) &&
      bearer_token_from_headers.present?
  end

  def extract_france_connect_client_infos_from_organizer
    france_connect_organizer = controller.france_connect_organizer

    {
      id: france_connect_organizer.client_attributes.client_id,
      name: france_connect_organizer.client_attributes.client_name,
      sub: france_connect_organizer.client_attributes.sub
    }
  end

  def extract_france_connect_params
    france_connect_organizer = controller.france_connect_organizer

    {
      id: france_connect_organizer.client_attributes.client_id,
      name: france_connect_organizer.client_attributes.client_name,
      identity: france_connect_organizer.service_user_identity.to_h
    }
  end

  def add_param_field(key, value)
    fields[:parameters] ||= {}
    fields[:parameters][key] = value
  end

  def mcp_params
    params.fetch(:mcp, {
      method: params.fetch(:method, nil),
      params: params.fetch(:params, {})
    }).permit(:name, params: {}).to_h
  end

  def mcp_tool_calling?
    params[:method].present? &&
      params[:method] == 'tools/call'
  end

  def hashed_for_logs(data)
    Digest::SHA512.hexdigest("#{Siade.credentials[:api_particulier_log_salt_key]}:#{data}")
  end
end
