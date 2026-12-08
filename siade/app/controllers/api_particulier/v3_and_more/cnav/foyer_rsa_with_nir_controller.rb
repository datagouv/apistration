class APIParticulier::V3AndMore::CNAV::FoyerRSAWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::FoyerRSA::WithNIR }

  private

  def nir_scope
    'cnav_foyer_rsa_modalite_appel_nir'
  end

  def organizer_class
    CNAV::FoyerRSA::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::FoyerRSASerializer
  end
end
