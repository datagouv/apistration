class INSEE::Metadonnees::ValidateResponse < INSEE::ValidateResponse
  declares_no_specific_errors!

  private

  def use_mocked_data?
    context.mocked_data.present?
  end

  def valid_json?
    json_body.any? &&
      json_body[0]['code'].present?
  end
end
