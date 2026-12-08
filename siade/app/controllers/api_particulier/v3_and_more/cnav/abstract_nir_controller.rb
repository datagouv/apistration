class APIParticulier::V3AndMore::CNAV::AbstractNIRController < APIParticulier::V3AndMore::BaseController
  protected

  def cache_key
    "#{request.path}:#{api_params.to_query}"
  end

  private

  def authorize_access_to_resource!
    return if current_user.scope?(nir_scope) && data_scopes_authorized?

    raise NotAuthorizedError
  end

  def data_scopes_authorized?
    ScopesAuthorizationService.new(current_user.scopes - [nir_scope], resource_name).allow?
  end

  def nir_scope
    raise NotImplementedError
  end

  def api_params
    nir_parameters = params.permit(:nir, :nomNaissance, prenoms: [])

    {
      nir: nir_parameters[:nir],
      nom_naissance: nir_parameters[:nomNaissance],
      prenoms: nir_parameters[:prenoms]
    }
  end

  def organizer_params
    api_params.merge(request_id: request.request_id)
  end

  def organizer_class
    raise NotImplementedError
  end

  def expires_in
    1.hour
  end

  def organizer
    @organizer ||= retrieve_payload_data(organizer_class, cache: true, expires_in:)
  end
end
