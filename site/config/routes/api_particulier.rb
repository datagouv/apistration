constraints(APIParticulierDomainConstraint.new) do
  namespace :api do
    post '/datapass/api_particulier/webhook' => 'datapass_webhooks#api_particulier'
    post '/datapass/v2/api_particulier/webhook' => 'datapass_webhooks_v2#api_particulier'
    post '/datapass/v2/api_particulier_demarche_numerique/webhook' => 'datapass_webhooks_v2#api_particulier_demarche_numerique'
  end

  post '/auth/api_gouv_particulier', as: :login_api_gouv_particulier
  post '/auth/proconnect_api_particulier', as: :login_proconnect_particulier

  scope module: :api_particulier do
    get '/auth/:provider/callback', to: 'sessions#create_from_oauth', constraints: { provider: /proconnect_api_entreprise|proconnect_api_particulier/ }
    get '/auth/failure', to: 'sessions#failure'
    get '/robots.txt', to: RobotsTxt.new('particulier')
    get '/status/apis', to: 'pages#current_status', as: :api_particulier_current_status
  end

  namespace :api_particulier, path: '' do
    get '/', to: 'pages#home'

    get '/attestations/verification/:token', to: 'attestations#show', as: :attestation_verification

    scope '/editeurs/:editor_slug/habilitation/:token', controller: :editor_delegation_requests, as: :editor_delegation_request do
      get '/', action: :show
      patch '/delegue-protection-donnees', action: :update_data_protection_officer, as: :data_protection_officer
      get '/verification', action: :verification, as: :verification
      post '/signature', action: :sign, as: :signature
      get '/confirmation', action: :confirmation, as: :confirmation
      get '/cadre-juridique/:document_id', action: :cadre_juridique_document, as: :cadre_juridique_document
      get '/organisations', action: :organizations, as: :organizations
      get '/organisations/:siren', action: :edit_organization, as: :organization, constraints: { siren: /\d{9}/ }
      patch '/organisations/:siren', action: :update_organization, constraints: { siren: /\d{9}/ }
      get '/contact-metier', action: :contact_metier, as: :contact_metier
      patch '/contact-metier', action: :update_contact_metier
      get '/contact-metier/etablissements', action: :establishments_contact_metier, as: :establishments_contact_metier
      get '/contact-metier/:siret', action: :edit_establishment_contact_metier, as: :establishment_contact_metier, constraints: { siret: /\d{14}/ }
      patch '/contact-metier/:siret', action: :update_establishment_contact_metier, constraints: { siret: /\d{14}/ }
    end

    get '/stats', to: 'stats#index'
    get '/stats/:period', to: 'stats#section', as: :stats_section, constraints: { period: /week|month/ }
    get '/stats/:period/:indicator', to: 'stats#indicator', as: :stats_indicator, constraints: { period: /week|month/ }

    get '/catalogue', as: :endpoints, to: 'endpoints#index'
    get '/catalogue/*uid/exemple', as: :endpoint_example, to: 'endpoints#example'
    get '/catalogue/*uid/status', as: :endpoint_status, to: 'endpoints#status'
    get '/catalogue/*uid', as: :endpoint, to: 'endpoints#show'

    get '/open-api.yml', to: 'open_api#show', as: :openapi_definition
    get '/open-api-v2.yml', to: ->(env) { [200, {}, [APIParticulier::OpenAPIDefinition.instance.open_api_v2_definition_content]] }, as: :openapi_v2_definition
    get '/open-api-v3.yml', to: ->(env) { [200, {}, [APIParticulier::OpenAPIDefinition.instance.open_api_v3_definition_content]] }, as: :openapi_v3_definition
    get '/open-api-without-deprecated-paths.yml', to: ->(env) { [200, {}, [APIParticulier::OpenAPIDefinition.instance.open_api_without_deprecated_paths_definition_content]] }, as: :openapi_without_deprecated_definition

    get '/faq', to: 'faq#index', as: :faq_index
    get '/developpeurs', to: 'documentation#developers', as: :developers
    get '/developpeurs/openapi', to: 'pages#redoc', as: :developers_openapi
    get '/developpeurs/etat-des-fournisseurs', to: 'provider_pings#index', as: :provider_pings
    get '/developpeurs/etat-des-fournisseurs/statuts', to: 'provider_pings#statuses', as: :provider_pings_statuses
    get '/developpeurs/openapi-v2', to: 'pages#redoc_v2', as: :developers_openapi_v2
    get '/developpeurs/openapi-v3', to: 'pages#redoc_v3', as: :developers_openapi_v3
    get '/editeur/openapi', to: 'pages#redoc_editor', as: :editor_openapi
    get '/editeur/open-api.yml', to: ->(_env) { [200, { 'content-type' => 'text/yaml' }, [Rails.root.join('swagger/v1/openapi-editor.yaml').read]] }, as: :editor_openapi_definition
    get '/fiches', to: 'cas_usages#index', as: :cas_usages
    get '/fiches/:uid', to: 'cas_usages#show', as: :cas_usage
    get '/cas_usages/:uid', to: redirect('/fiches/%{uid}')
    get '/cas_usages', to: redirect('/fiches')

    get '/compte/se-connecter', to: 'sessions#new', as: :login
    get '/compte/dev-login', to: 'sessions#dev_login', as: :dev_login
    get '/compte/deconnexion', to: 'sessions#destroy', as: :logout
    get '/compte/apres-deconnexion', to: 'sessions#after_logout', as: :after_logout

    get '/compte', to: 'users#profile', as: :user_profile

    get '/compte/demandes', to: 'authorization_requests#index', as: :authorization_requests
    get '/compte/demandes/:id', to: 'authorization_requests#show', as: :authorization_request

    post '/compte/demandes/:authorization_request_id/delegations', to: 'delegations#create', as: :authorization_request_delegations
    delete '/compte/demandes/:authorization_request_id/delegations/:id', to: 'delegations#destroy', as: :authorization_request_delegation

    get '/compte/demandes/:authorization_request_id/jetons/nouveau', to: 'self_service_tokens#new', as: :new_authorization_request_token
    post '/compte/demandes/:authorization_request_id/jetons', to: 'self_service_tokens#create', as: :authorization_request_tokens
    get '/compte/jetons/:id/revoquer', to: 'self_service_tokens#revocation', as: :token_revocation
    post '/compte/jetons/:id/revoquer', to: 'self_service_tokens#revoke', as: :token_revoke
    get '/compte/jetons/:id/prolonger', to: 'token_extensions#new', as: :token_extension
    post '/compte/jetons/:id/prolonger', to: 'token_extensions#create', as: :token_extend

    get '/compte/jetons/:id/partager', to: 'transfer_tokens#new', as: :token_transfer
    get '/compte/jetons/:id', to: 'tokens#show', as: :token
    get '/compte/jetons/:id/renew', to: 'tokens#legacy_prolongation'
    get '/compte/jetons/:id/demande-prolongation', to: 'tokens#legacy_prolongation'
    get '/compte/jetons/:token_id/demarche_prolongation(/*step)', to: 'tokens#legacy_prolongation'
    get '/compte/jetons/:id/stats', to: 'tokens#stats', as: :token_stats
    get '/compte/jetons/:id/stats/last_requests', to: 'tokens#last_requests', as: :token_last_requests
    get '/compte/jetons/:id/stats/:period', to: 'tokens#stats_period', as: :token_stats_period, constraints: { period: /last_10_minutes|last_30_hours|last_8_days/ }

    post '/compte/jetons/:id/partager', to: 'transfer_tokens#create', as: :token_create_magic_link

    get 'public/jetons/:access_token', to: 'public_token_magic_links#show', as: :token_show_magic_link

    get '/blog/:id', to: 'blog_posts#show', as: :blog_post

    get '/nouveautes', to: 'changelogs#index', as: :changelogs
    post '/nouveautes/inscription', to: 'changelog_subscriptions#create', as: :changelog_subscribe
    delete '/nouveautes/inscription', to: 'changelog_subscriptions#destroy', as: :changelog_unsubscribe
    get '/nouveautes/desinscription/:token', to: 'changelog_subscriptions#destroy_via_token', as: :changelog_unsubscribe_token

    get '/infolettre', to: 'pages#newsletter', as: :newsletter
    post '/infolettre', to: 'newsletter_subscriptions#create', as: :newsletter_subscribe
    get '/infolettre/confirmation', to: 'newsletter_subscriptions#confirmed', as: :newsletter_confirmed
    get '/mentions-legales', to: 'pages#mentions', as: :mentions
    get '/cgu', to: 'pages#cgu', as: :cgu
    get '/donnees_personnelles', to: 'pages#donnees_personnelles', as: :donnees_personnelles
    get '/accessibilite', to: 'pages#accessibility', as: :accessibilite
    get '/plan-du-site', to: 'pages#sitemap', as: :sitemap

    get '/datapass', to: 'reporters#index', as: :dashboard_reporter

    get '/facilitateurs', to: 'facilitators#show', as: :facilitators
    post '/facilitateurs', to: 'facilitators#create'
    delete '/facilitateurs', to: 'facilitators#destroy'
  end
end
