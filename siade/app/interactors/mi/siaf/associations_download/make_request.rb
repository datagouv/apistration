class MI::SIAF::AssociationsDownload::MakeRequest < MI::SIAF::FondationsDownload::MakeRequest
  protected

  def request_uri
    URI("#{siaf_url}/api/v1/associations/#{rna}/attachment/#{file_id}")
  end

  private

  def rna
    context.params[:rna]
  end
end
