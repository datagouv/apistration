class APIParticulier::V3AndMore::CNAV::AllocationSoutienFamilialWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::AllocationSoutienFamilial::WithNIR }

  private

  def nir_scope
    'allocation_soutien_familial_modalite_appel_nir'
  end

  def organizer_class
    CNAV::AllocationSoutienFamilial::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::AllocationSoutienFamilial
  end
end
