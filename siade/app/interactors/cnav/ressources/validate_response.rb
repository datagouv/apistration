class CNAV::Ressources::ValidateResponse < CNAV::ValidateGatewayResponse
  RESTITUTED_STATUS = 'DONNEES_RESTITUEES'.freeze
  NO_RESOURCE_STATUS = 'AUCUNE_RESSOURCE'.freeze

  UNIDENTIFIED_PERSON_ERROR_CODE = 40_409

  raises ProviderUnprocessableEntityError, reason: :unidentified_person

  def call
    super

    unknown_provider_response! unless restituted_resources? || no_resource?
  end

  protected

  def resource_not_found!
    return unknown_provider_response! unless valid_json? && error_code_number == UNIDENTIFIED_PERSON_ERROR_CODE

    unprocessable_entity!(:unidentified_person)
  end

  private

  def no_resource?
    json_body['statutRestitution'] == NO_RESOURCE_STATUS &&
      json_body['ressources'].blank? &&
      %w[montantsNetSocialParAnnee montantsNetFiscalParAnnee].all? { |key| no_monthly_amount?(json_body.dig('totauxMontants', key)) }
  end

  def no_monthly_amount?(montants_par_annee)
    Array(montants_par_annee).all? { |montants_annee| montants_annee['montantsParMois'].blank? }
  end

  def restituted_resources?
    json_body['statutRestitution'] == RESTITUTED_STATUS &&
      complete_totals? &&
      known_ressource_types?
  end

  def complete_totals?
    %w[dateDebut dateFin montantsNetSocialParAnnee montantsNetFiscalParAnnee].all? do |key|
      json_body.dig('totauxMontants', key).present?
    end
  end

  def known_ressource_types?
    ressources = json_body['ressources']

    ressources.present? &&
      ressources.all? { |ressource| CNAV::Ressources::BuildResource::RESSOURCE_TYPES.value?(ressource['type']) }
  end
end
