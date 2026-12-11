class MI::SIAF::FondationsDownload::UploadDocument < UploadDocumentOrganizer
  organize Documents::Upload

  def source_file_content
    response.body
  end

  def file_type
    mime_type = context.params[:mime_type].to_s.downcase

    Marcel::Magic.new(mime_type).extensions.first || mime_type[/\A[a-z0-9]{2,5}\z/] || 'bin'
  end

  def filename
    'piece_jointe_fondation_siaf'
  end
end
