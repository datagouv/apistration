EditorDelegationCampaign::EstablishmentsFilter = Data.define(:search, :incomplete_only) do
  def self.from_params(params)
    new(search: params[:recherche].to_s.gsub(/[[:space:]]+/, ' ').strip, incomplete_only: params[:a_completer] == '1')
  end

  def active?
    search.present? || incomplete_only
  end

  def keeps?(row)
    (!incomplete_only || row.missing.any?) && matches?(row.request)
  end

  private

  def matches?(request)
    term = search.downcase
    term.empty? || request.siret.include?(term.delete(' ')) || request.contact_email.include?(term)
  end
end
