class CNAV::ValidateResponse < CNAV::ValidateGatewayResponse
  SNGI_UNIDENTIFIED_MESSAGE = "Les paramètres fournis ne permettent pas d'identifier un allocataire.".freeze

  raises ProviderUnprocessableEntityError, reason: :unidentified_person

  ALLOCATAIRE_NOT_REFERENCED = raises ::NotFoundError,
    provider: 'CNAF & MSA',
    title: 'Allocataire non référencé',
    detail: "L'allocataire n'est pas référencé auprès des caisses éligibles",
    meta: { origin: 'RNCPS' },
    attests: :no_result

  FILE_NOT_FOUND_CNAF = raises ::NotFoundError,
    provider: 'CNAF',
    title: 'Dossier allocataire absent CNAF',
    detail: "Le dossier allocataire n'a pas été trouvé auprès de la CNAF.",
    meta: { origin: 'CNAF' },
    attests: :no_result

  FILE_NOT_FOUND_MSA = raises ::NotFoundError,
    provider: 'MSA',
    title: 'Dossier allocataire absent MSA',
    detail: "Le dossier allocataire n'a pas été trouvé auprès de la MSA.",
    meta: { origin: 'MSA' },
    attests: :no_result

  FILE_NOT_FOUND_RNCPS = raises ::NotFoundError,
    provider: 'RNCPS',
    title: 'Dossier allocataire absent RNCPS',
    detail: "Le dossier allocataire n'a pas été trouvé auprès du RNCPS.",
    meta: { origin: 'RNCPS' }

  FILE_NOT_FOUND_PER_REGIME = {
    'CNAF' => FILE_NOT_FOUND_CNAF,
    'MSA' => FILE_NOT_FOUND_MSA,
    'RNCPS' => FILE_NOT_FOUND_RNCPS
  }.freeze

  protected

  def resource_not_found!
    return unknown_provider_response! unless valid_json?
    return sub_provider_error! if sub_provider_error?

    return regime_not_found_error(regime) if regime.present?

    unknown_provider_response!('Une erreur inattendue est survenue lors de la collecte des données')
  end

  def sub_provider_error?
    sub_provider_error_from_sngi? || sub_provider_error_from_rncps?
  end

  def sub_provider_error!
    return unprocessable_entity!(:unidentified_person, SNGI_UNIDENTIFIED_MESSAGE) if sub_provider_error_from_sngi?

    fail_with_error!(build_declared_error(ALLOCATAIRE_NOT_REFERENCED)) if sub_provider_error_from_rncps?
  end

  def regime_not_found_error(regime)
    declaration = FILE_NOT_FOUND_PER_REGIME[regime]

    fail_with_error!(build_declared_error(declaration)) if declaration
  end

  private

  def sub_provider_error_from_sngi?
    [40_409].include?(error_code_number)
  end

  def sub_provider_error_from_rncps?
    [40_406, 40_412].include?(error_code_number)
  end
end
