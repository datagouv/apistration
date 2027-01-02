class APIParticulier::ErrorsController < APIParticulierController
  include GlobalHTTPErrorsManagement

  skip_before_action :require_recent_authentication_to_impersonate

  layout 'api_particulier/no_container'
end
