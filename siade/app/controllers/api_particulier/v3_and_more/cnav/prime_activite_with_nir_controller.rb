class APIParticulier::V3AndMore::CNAV::PrimeActiviteWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::PrimeActivite::WithNIR }

  private

  def nir_scope
    'prime_activite_modalite_appel_nir'
  end

  def organizer_class
    CNAV::PrimeActivite::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::PrimeActivite
  end
end
