class APIParticulier::V3AndMore::CNAV::AllocationRentreeScolaireWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::AllocationRentreeScolaire::WithNIR }

  private

  def nir_scope
    'cnav_allocation_rentree_scolaire_modalite_appel_nir'
  end

  def organizer_class
    CNAV::AllocationRentreeScolaire::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::AllocationRentreeScolaire
  end
end
