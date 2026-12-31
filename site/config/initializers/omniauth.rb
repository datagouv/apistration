OmniAuth.config.logger = Rails.logger

OmniAuth.config.on_failure = proc do |env|
  OmniAuth::FailureEndpoint.new(env).redirect_to_failure
end

module ProConnectConfig
  module_function

  def host(type)
    case Rails.env
    when 'development', 'test'
      port = ENV['DOCKER'].present? ? 5000 : ENV.fetch('PORT', 3000)
      "http://#{type}.api.localtest.me:#{port}"
    when 'sandbox', 'staging'
      "https://#{Rails.env}.#{type}.api.gouv.fr"
    when 'production'
      "https://#{type}.api.gouv.fr"
    end
  end

  def client_id
    AdminApientreprise.credentials[:proconnect_client_id]
  end

  def client_secret
    AdminApientreprise.credentials[:proconnect_client_secret]
  end

  def domain
    AdminApientreprise.credentials[:proconnect_url]
  end

  def redirect_uri(type)
    "#{host(type)}/auth/proconnect_api_#{type}/callback"
  end

  def scope
    'openid given_name usual_name email uid idp_id siret phone'
  end
end

module OmniAuth
  module Strategies
    module ProconnectAuthorizationErrors
      REFUSAL_ERRORS = %w[access_denied invalid_request].freeze

      def callback_phase
        return super unless request.params['error']

        verify_state!(request.params['state'])
        track_authorization_error
        fail!(authorization_failure, authorization_error)
      end

      private

      def authorization_failure
        REFUSAL_ERRORS.include?(request.params['error']) ? 'proconnect_refused' : 'proconnect_error'
      end

      def authorization_error
        Proconnect::Error.new(authorization_error_details)
      end

      def authorization_error_details
        request.params.values_at('error', 'error_description').inspect.truncate(300)
      end

      def track_authorization_error
        MonitoringService.instance.track(
          'OAuth security: ProConnect returned an error',
          level: 'warning',
          context: { provider: name, error: authorization_error_details }
        )
      end
    end

    class Proconnect
      prepend ProconnectAuthorizationErrors

      REQUIRED_ACR_VALUES = %w[eidas1-mfa eidas2 eidas3].freeze

      extra do
        {
          raw_info: @userinfo,
          acr: id_token_claims['acr']
        }
      end

      private

      def verify_state!(returned_state)
        raise Error, 'the state of the callback is not the one of the pending request' if current_state.blank? || returned_state != current_state

        session.delete('omniauth.state')
      end

      def authorization_uri
        URI(discovered_configuration['authorization_endpoint']).tap do |endpoint|
          endpoint.query = URI.encode_www_form(
            response_type: 'code',
            client_id: options[:client_id],
            redirect_uri: options[:redirect_uri],
            scope: options[:scope],
            state: store_new_state!,
            nonce: store_new_nonce!,
            claims: required_acr_claims.to_json
          )
        end
      end

      def id_token_claims
        JSON::JWT.decode(session['omniauth.pc.id_token'], :skip_verification)
      end

      def required_acr_claims
        {
          id_token: {
            acr: { essential: true, values: REQUIRED_ACR_VALUES }
          }
        }
      end
    end

    class ProconnectApiEntreprise < Proconnect
      option :name, :proconnect_api_entreprise
    end

    class ProconnectApiParticulier < Proconnect
      option :name, :proconnect_api_particulier
    end
  end
end

Rails.application.config.middleware.use OmniAuth::Builder do
  %i[entreprise particulier].each do |type|
    provider(
      "proconnect_api_#{type}",
      {
        client_id: ProConnectConfig.client_id,
        client_secret: ProConnectConfig.client_secret,
        proconnect_domain: ProConnectConfig.domain,
        redirect_uri: ProConnectConfig.redirect_uri(type),
        post_logout_redirect_uri: ProConnectConfig.host(type),
        scope: ProConnectConfig.scope
      }
    )
  end
end
