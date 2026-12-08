class APIParticulier::V3AndMore::CNAV::QuotientFamilialWithNIRController < APIParticulier::V3AndMore::CNAV::AbstractNIRController
  nomenclature organizers: { 3 => ::CNAV::QuotientFamilialV2::WithNIR }

  private

  def nir_scope
    'cnaf_quotient_familial_modalite_appel_nir'
  end

  def organizer_class
    CNAV::QuotientFamilialV2::WithNIR
  end

  def serializer_module
    ::APIParticulier::CNAV::QuotientFamilial
  end

  def api_params
    super.merge(params.permit(:mois, :annee).to_h.symbolize_keys.slice(:mois, :annee))
  end

  def expires_in
    24.hours
  end
end
