class APIParticulier::V3AndMore::CNAV::RevenuSolidariteActiveWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::RevenuSolidariteActive::WithNIR }

  private

  def nir_scope
    'revenu_solidarite_active_modalite_appel_nir'
  end

  def organizer_class
    CNAV::RevenuSolidariteActive::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::RevenuSolidariteActive
  end
end
