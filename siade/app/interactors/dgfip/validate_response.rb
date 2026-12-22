class DGFIP::ValidateResponse < ValidateResponse
  def runtime_error?
    http_internal_error? &&
      valid_json? &&
      error_code_in_body?
  end

  private

  def error_code_in_body?
    payload = Hash.try_convert(json_body) || {}
    error = Hash.try_convert(payload['erreur']) || {}

    error['code']
  end
end
