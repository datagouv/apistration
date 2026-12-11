class DGFIP::TVA < RetrieverOrganizer
  organize ValidateSiren,
    DGFIP::TVA::BuildTVANumberFromSiren,
    DGFIP::TVA::MakeRequest,
    DGFIP::TVA::EnsureTableIsPopulated,
    DGFIP::TVA::ValidateResponse,
    DGFIP::TVA::SelectTVANumber,
    DGFIP::TVA::FetchRefreshDate,
    DGFIP::TVA::BuildResource

  def provider_name
    'DGFIP - TVA'
  end
end
