class APIEntreprise::ErrorsController < APIEntrepriseController
  include GlobalHTTPErrorsManagement

  skip_before_action :require_recent_authentication_to_impersonate

  layout 'api_entreprise/no_container'
end
