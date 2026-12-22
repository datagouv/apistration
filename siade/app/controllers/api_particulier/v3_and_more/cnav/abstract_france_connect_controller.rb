class APIParticulier::V3AndMore::CNAV::AbstractFranceConnectController < APIParticulier::V3AndMore::BaseController
  include APIParticulier::RequiresFranceConnect

  protected

  def cache_key
    "#{request.path}:#{api_params.to_json}"
  end

  private

  def api_params
    civility_parameters_from_france_connect
  end

  def organizer_params
    api_params.merge({ request_id: request.request_id })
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
