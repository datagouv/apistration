class APIParticulier::V3AndMore::CNAV::RessourcesWithFranceConnectController < APIParticulier::V3AndMore::BaseController
  include APIParticulier::RequiresFranceConnect

  nomenclature organizers: { 3 => ::CNAV::Ressources }

  private

  def organizer_params
    civility_parameters_from_france_connect.merge({ request_id: request.request_id })
  end

  def serializer_module
    ::APIParticulier::CNAV::RessourcesSerializer
  end

  def organizer
    @organizer ||= retrieve_payload_data(::CNAV::Ressources)
  end
end
