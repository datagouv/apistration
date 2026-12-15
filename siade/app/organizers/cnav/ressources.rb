class CNAV::Ressources < CNAV::RetrieverOrganizer
  organize CNAV::ValidateParams,
    CNAV::Authenticate,
    CNAV::Ressources::MakeRequest,
    CNAV::Ressources::ValidateResponse,
    CNAV::Ressources::BuildResource

  def provider_name
    'Sécurité sociale'
  end

  def dss_prestation_name
    'ressources'
  end
end
