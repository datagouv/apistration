class APIEntreprise::MI::SIAF::FondationsSerializer::V3 < APIEntreprise::MI::SIAF::BaseSerializer
  attributes :identifiants,
    :identite,
    :service_instructeur,
    :activites,
    :filiation,
    :dirigeants

  attribute :beneficiaires_effectifs, if: -> { scope?(:fondations_mi_siaf_beneficiaires_effectifs) }

  attribute :situation_financiere do
    if scope?(:fondations_mi_siaf_controle)
      data.situation_financiere
    else
      data.situation_financiere.slice(:annees_subventions_publiques)
    end
  end

  attribute :documents do
    documents_served_to_scopes
  end

  private

  def download_proxy_controller
    'api_entreprise/siaf_fondations_proxy'
  end

  def organisme_identifier
    { rnf: data.identifiants[:rnf] }
  end
end
