class MI::SIAF::AssociationsDossiers::MakeRequest < MI::SIAF::MakeRequest
  protected

  def mocking_params
    {
      rna:
    }
  end

  def request_uri
    URI("#{siaf_url}/api/v1/associations/#{rna}/dossiers")
  end

  private

  def rna
    context.params[:rna].upcase
  end
end
