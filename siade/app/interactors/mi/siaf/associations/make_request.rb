class MI::SIAF::Associations::MakeRequest < MI::SIAF::MakeRequest
  protected

  def mocking_params
    {
      siren_or_siret_or_rna:
    }
  end

  def request_uri
    URI("#{siaf_url}/api/v1/associations/#{association_path}")
  end

  private

  def association_path
    if Siret.new(siren_or_siret_or_rna).valid?
      "by_siret/#{siren_or_siret_or_rna}"
    elsif Siren.new(siren_or_siret_or_rna).valid?
      "by_siren/#{siren_or_siret_or_rna}"
    else
      siren_or_siret_or_rna.upcase
    end
  end

  def siren_or_siret_or_rna
    context.params[:siren_or_siret_or_rna]
  end
end
