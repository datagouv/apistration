class CNAV::Ressources < CNAV::RetrieverOrganizer
  organize CNAV::ValidateParams,
    CNAV::Ressources::MakeRequest

  def provider_name
    'Sécurité sociale'
  end

  def dss_prestation_name
    'ressources'
  end
end
