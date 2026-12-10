class DGEFP::DiplomesCertifications < RetrieverOrganizer
  organize DGEFP::DiplomesCertifications::ValidateParams,
    DGEFP::DiplomesCertifications::MakeRequest

  def provider_name
    'DGEFP'
  end
end
