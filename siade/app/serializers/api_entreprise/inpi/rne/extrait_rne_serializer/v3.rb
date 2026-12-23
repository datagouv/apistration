class APIEntreprise::INPI::RNE::ExtraitRNESerializer::V3 < APIEntreprise::V3AndMore::BaseSerializer
  attribute :document_url do
    download_proxy_url(
      controller: 'api_entreprise/inpi_proxy',
      target: 'extrait',
      document_id: data.identite_entreprise[:siren]
    )
  end

  attributes :identite_entreprise,
    :dirigeants_et_associes,
    :etablissements,
    :diffusion_insee,
    :diffusion_commerciale,
    :etablissements_fermes_total,
    :observations
end
