class MI::SIAF::Associations < RetrieverOrganizer
  organize MI::SIAF::Associations::ValidateParams,
    MI::SIAF::Associations::MakeRequest,
    MI::SIAF::Associations::ValidateResponse,
    MI::SIAF::Associations::BuildResource

  def provider_name
    'SIAF'
  end
end
