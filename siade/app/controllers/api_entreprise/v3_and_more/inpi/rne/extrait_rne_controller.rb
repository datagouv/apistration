class APIEntreprise::V3AndMore::INPI::RNE::ExtraitRNEController < APIEntreprise::V3AndMore::BaseController
  include APIEntreprise::INPIRNECache

  nomenclature organizers: { 3 => ::INPI::RNE::ExtraitRNE }

  private

  def organizer_params
    {
      siren: params.require(:siren)
    }
  end

  def serializer_module
    ::APIEntreprise::INPI::RNE::ExtraitRNESerializer
  end

  def organizer
    @organizer ||= retrieve_payload_data(::INPI::RNE::ExtraitRNE, cache: true, expires_in:)
  end
end
