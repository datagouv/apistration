class APIParticulier::V3AndMore::CNAV::ComplementaireSanteSolidaireWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::ComplementaireSanteSolidaire::WithNIR }

  private

  def nir_scope
    'complementaire_sante_solidaire_modalite_appel_nir'
  end

  def organizer_class
    CNAV::ComplementaireSanteSolidaire::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::ComplementaireSanteSolidaire
  end
end
