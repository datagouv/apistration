class APIEntreprise::V3AndMore::MI::SIAF::AssociationsDossiersController < APIEntreprise::V3AndMore::BaseController
  nomenclature organizers: { 3 => ::MI::SIAF::AssociationsDossiers }

  private

  def organizer_params
    {
      rna: params.require(:rna)
    }
  end

  def serializer_module
    ::APIEntreprise::MI::SIAF::AssociationsDossiersSerializer
  end

  def organizer
    @organizer ||= retrieve_payload_data(::MI::SIAF::AssociationsDossiers)
  end
end
