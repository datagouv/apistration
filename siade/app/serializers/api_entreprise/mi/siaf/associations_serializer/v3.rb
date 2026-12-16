class APIEntreprise::MI::SIAF::AssociationsSerializer::V3 < APIEntreprise::MI::SIAF::BaseSerializer
  SCOPE_PAR_CLE_DE_SITUATION_FINANCIERE = {
    liberalites: :associations_mi_siaf_controle,
    periodes_autorisation_appel_generosite_publique: :associations_mi_siaf_comptes,
    annees_appel_generosite_publique: :associations_mi_siaf_controle,
    appels_generosite_publique: :associations_mi_siaf_controle,
    annees_financements_etrangers: :associations_mi_siaf_controle,
    financements_etrangers: :associations_mi_siaf_controle,
    activites_internationales: :associations_mi_siaf_controle,
    comptes_annuels: :associations_mi_siaf_comptes
  }.freeze

  attributes :identifiants,
    :identite,
    :filiation,
    :service_instructeur,
    :etablissements,
    :activites,
    :periodes_utilite_publique,
    :periodes_grande_capacite_juridique,
    :dirigeants

  attribute :beneficiaires_effectifs, if: -> { scope?(:associations_mi_siaf_beneficiaires_effectifs) }
  attribute :personnes_morales_liees, if: -> { scope?(:associations_mi_siaf_comptes) }

  attributes :union

  attribute :situation_financiere do
    data.situation_financiere.select do |cle, _|
      scope = SCOPE_PAR_CLE_DE_SITUATION_FINANCIERE[cle]

      scope.nil? || scope?(scope)
    end
  end

  attributes :conformite_comptable

  attribute :patrimoine, if: -> { scope?(:associations_mi_siaf_controle) }

  attribute :documents do
    documents_served_to_scopes
  end

  meta do |association|
    { date_derniere_mise_a_jour: association.date_derniere_mise_a_jour }
  end

  private

  def download_proxy_controller
    'api_entreprise/siaf_associations_proxy'
  end

  def organisme_identifier
    { rna: data.identifiants[:rna] }
  end
end
