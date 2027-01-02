Rails.application.routes.draw do
  constraints(DirectPodRequestConstraint.new) do
    get '/healthz', to: 'health#show'
    get '/healthz/database', to: 'health#database'
  end

  GoodJob::Engine.middleware.use(Rack::Auth::Basic) do |username, password|
    ActiveSupport::SecurityUtils.secure_compare(Digest::SHA256.hexdigest(username), Digest::SHA256.hexdigest(AdminApientreprise.credentials[:workers_ui_username])) &
      ActiveSupport::SecurityUtils.secure_compare(Digest::SHA256.hexdigest(password), Digest::SHA256.hexdigest(AdminApientreprise.credentials[:workers_ui_password]))
  end
  mount GoodJob::Engine => '/workers'

  get '/admin', to: redirect('/admin/accueil', status: 302)

  namespace :admin do
    resource :reauthentication, only: %i[show], path: 'verification'
    resource :dashboard, only: %i[show], path: 'accueil'
    resource :user_request_subscription, only: %i[update], path: 'accueil/notifications'
    resources :users, only: %i[index edit update] do
      post :impersonate, on: :member
      post :stop_impersonating, on: :collection
      resources :tokens, only: %i[index new create] do
        resource :ban, only: %i[new create], controller: 'tokens/bans'
      end
    end
    resources :editors, only: %i[index show new create update] do
      resources :editor_tokens, only: %i[create]
      resources :members, only: %i[create destroy], controller: 'editor_members'
      resources :contacts, only: %i[create edit update destroy], controller: 'editor_contacts'
      resources :use_cases, only: %i[new create edit update destroy], controller: 'editor_use_cases'
      resources :delegation_campaigns, only: %i[new create show edit update destroy], controller: 'editor_delegation_campaigns' do
        get :preview, on: :collection
        resource :import, only: %i[create show], controller: 'editor_delegation_imports' do
          get :preview, to: redirect('/admin/editors/%{editor_id}/delegation_campaigns/%{delegation_campaign_id}')
          post :preview
        end
        resources :documents, only: %i[create show], controller: 'editor_delegation_documents'
        resources :requests, only: %i[show destroy], controller: 'editor_delegation_requests'
      end
    end
    resources :authorization_requests, only: %i[index show], path: 'habilitations' do
      resource :security_settings, only: %i[update], controller: 'authorization_request_security_settings'
      resource :suspension, only: %i[create destroy], controller: 'authorization_request_suspensions'
      resource :follow_up, only: %i[update], controller: 'authorization_request_follow_ups', path: 'suivi'
      resource :traffic, only: %i[show], controller: 'authorization_request_traffic', path: 'trafic'
      resources :ignored_security_problems, only: %i[new create destroy], path: 'problemes-ignores'
      resources :editor_delegations, only: %i[create destroy], controller: 'authorization_request_editor_delegations', path: 'delegations'
    end
    resources :security_reviews, only: %i[index], path: 'suivi-securisation'
    resources :provider_dashboards, only: %i[index show], path: 'providers' do
      member do
        get :global_section
        get :success_section
        get :duration_section
        get :consumers_section
        get :habilitations_section
        get :consumers_export
        get :habilitations_export
      end
      resources :members, only: %i[index create edit update destroy], controller: 'provider_members', path: 'membres'
      resources :incident_notifications, only: %i[new create], controller: 'provider_incident_notifications', path: 'incidents' do
        collection do
          get :preview, to: redirect('/admin/providers/%{provider_dashboard_id}/incidents/new')
          post :preview
        end
      end
    end
    resources :provider_incident_notifications, only: %i[index], path: 'incidents-fournisseurs'
    resources :audit_notifications, only: %i[index new create]
    resources :api_requests, only: %i[index create]
    resources :admin_activities, only: %i[index], path: 'journal'
    resources :telex_entries, only: %i[index], path: 'telex'
    resource :facilitators, only: %i[show], path: 'facilitateurs'
    resources :user_requests, only: [], path: 'demandes-usagers' do
      member do
        post :accept, path: 'accepter'
        post :refuse, path: 'refuser'
      end
    end
  end

  get '/editeur', to: redirect('/editeur/habilitations'), as: :editor

  namespace :editor, path: 'editeur' do
    resource :settings, only: %i[show update], path: 'parametres'
    resource :allowed_ips_change_request, only: %i[new create destroy], path: 'parametres/adresses-ip', path_names: { new: 'modifier' }
    resources :contacts, only: %i[create edit update destroy], path: 'parametres/contacts', path_names: { edit: 'modifier' }
    resources :use_cases, only: %i[new create edit update destroy], path: 'parametres/cas-usage', path_names: { new: 'nouveau', edit: 'modifier' }
    resources :authorization_requests, only: %i[index], path: 'habilitations' do
      resource :token, only: %i[create], path: 'jeton', controller: 'authorization_request_tokens'
    end
    resources :delegations, only: %i[index], path: 'delegations'
    resources :tokens, only: %i[index create edit update] do
      member do
        post :rotate
        patch :revoke
      end
    end

    constraints(EditorAPIDomainConstraint.new) do
      namespace :api, defaults: { format: :json } do
        namespace :v1 do
          resources :delegations, only: %i[index]
        end
      end
    end
  end

  get '/fournisseur', to: 'provider/dashboard#index', as: :provider

  scope path: 'fournisseur/:provider_uid', as: :provider do
    get '/tableau-de-bord', to: 'provider/dashboard#show', as: :dashboard
    get '/tableau-de-bord/global', to: 'provider/dashboard#global_section', as: :dashboard_global
    get '/tableau-de-bord/success', to: 'provider/dashboard#success_section', as: :dashboard_success
    get '/tableau-de-bord/duration', to: 'provider/dashboard#duration_section', as: :dashboard_duration
    get '/tableau-de-bord/consumers', to: 'provider/dashboard#consumers_section', as: :dashboard_consumers
    get '/tableau-de-bord/habilitations', to: 'provider/dashboard#habilitations_section', as: :dashboard_habilitations
    get '/consumers.csv', to: 'provider/dashboard#consumers_export', as: :consumers_csv
    get '/habilitations.csv', to: 'provider/dashboard#habilitations_export', as: :habilitations_csv
  end

  namespace :api do
    resources :frontal, only: :index
  end

  draw(:api_entreprise)
  draw(:api_particulier)
end
