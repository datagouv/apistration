class APIParticulier::V3AndMore::CNAV::AllocationEnfantHandicapeWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::AllocationEnfantHandicape::WithNIR }

  private

  def nir_scope
    'cnav_allocation_enfant_handicape_modalite_appel_nir'
  end

  def organizer_class
    CNAV::AllocationEnfantHandicape::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::AllocationEnfantHandicape
  end
end
