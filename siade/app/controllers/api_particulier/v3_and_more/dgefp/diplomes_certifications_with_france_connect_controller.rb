class APIParticulier::V3AndMore::DGEFP::DiplomesCertificationsWithFranceConnectController < APIParticulier::V3AndMore::BaseController
  include APIParticulier::RequiresFranceConnect

  nomenclature organizers: { 3 => ::DGEFP::DiplomesCertifications }

  private

  def organizer_params
    civility_parameters_from_france_connect
  end

  def serializer_module
    ::APIParticulier::DGEFP::DiplomesCertificationsSerializer
  end

  def organizer
    @organizer ||= retrieve_payload_data(::DGEFP::DiplomesCertifications)
  end
end
