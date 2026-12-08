class APIParticulier::V3AndMore::CNAV::AllocationAdulteHandicapeWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::AllocationAdulteHandicape::WithNIR }

  private

  def nir_scope
    'allocation_adulte_handicape_modalite_appel_nir'
  end

  def organizer_class
    CNAV::AllocationAdulteHandicape::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::AllocationAdulteHandicape
  end
end
