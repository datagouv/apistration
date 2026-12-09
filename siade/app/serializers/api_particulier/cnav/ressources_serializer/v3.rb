class APIParticulier::CNAV::RessourcesSerializer::V3 < APIParticulier::V3AndMore::BaseSerializer
  attribute :totaux_mensuels, if: -> { scope?(:cnav_ressources_totaux) }
  attribute :revenus_activite, if: -> { scope?(:cnav_ressources_revenus_activite) }
  attribute :revenus_remplacement, if: -> { scope?(:cnav_ressources_revenus_remplacement) }
  attribute :prestations_sociales, if: -> { scope?(:cnav_ressources_prestations_sociales) }

  meta do |resource|
    { periode: resource.periode }
  end
end
