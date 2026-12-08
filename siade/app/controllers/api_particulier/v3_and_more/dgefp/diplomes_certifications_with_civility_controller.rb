class APIParticulier::V3AndMore::DGEFP::DiplomesCertificationsWithCivilityController < APIParticulier::V3AndMore::BaseController
  include APIParticulier::CivilityParameters

  nomenclature organizers: { 3 => ::DGEFP::DiplomesCertifications }

  private

  def organizer_params
    civility_parameters
  end

  def serializer_module
    ::APIParticulier::DGEFP::DiplomesCertificationsSerializer
  end

  def organizer
    @organizer ||= retrieve_payload_data(::DGEFP::DiplomesCertifications)
  end
end
