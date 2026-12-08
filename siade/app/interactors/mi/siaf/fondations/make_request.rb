class MI::SIAF::Fondations::MakeRequest < MI::SIAF::MakeRequest
  protected

  def mocking_params
    {
      siren_or_siret_or_rnf: siren_or_siret_or_rnf.downcase
    }
  end

  def request_uri
    URI("#{siaf_url}/api/v1/fondations/#{fondation_path}")
  end

  private

  def fondation_path
    if Siret.new(siren_or_siret_or_rnf).valid?
      "by_siret/#{siren_or_siret_or_rnf}"
    elsif Siren.new(siren_or_siret_or_rnf).valid?
      "by_siren/#{siren_or_siret_or_rnf}"
    else
      siren_or_siret_or_rnf.upcase
    end
  end

  def siren_or_siret_or_rnf
    context.params[:siren_or_siret_or_rnf]
  end
end
