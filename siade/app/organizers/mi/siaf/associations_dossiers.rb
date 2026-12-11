class MI::SIAF::AssociationsDossiers < RetrieverOrganizer
  organize MI::SIAF::AssociationsDossiers::ValidateParams,
    MI::SIAF::AssociationsDossiers::MakeRequest,
    MI::SIAF::AssociationsDossiers::ValidateResponse,
    MI::SIAF::AssociationsDossiers::BuildResource

  def provider_name
    'SIAF'
  end
end
