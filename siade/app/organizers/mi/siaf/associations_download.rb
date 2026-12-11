class MI::SIAF::AssociationsDownload < RetrieverOrganizer
  organize MI::SIAF::AssociationsDownload::MakeRequest,
    MI::SIAF::FondationsDownload::ValidateResponse,
    MI::SIAF::AssociationsDownload::UploadDocument,
    MI::SIAF::FondationsDownload::BuildResource

  def provider_name
    'SIAF'
  end
end
