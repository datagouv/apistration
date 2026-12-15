class GIPMDS::ServiceCivique < RetrieverOrganizer
  organize GIPMDS::ServiceCivique::ValidateParams,
    GIPMDS::ServiceCivique::MakeRequest

  def provider_name
    'GIP-MDS'
  end
end
