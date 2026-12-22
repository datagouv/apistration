class DGFIP::LiassesFiscales::ValidateResponse < DGFIP::ValidateResponse
  declares_no_specific_errors!

  def call
    handle_provider_failures

    if http_not_found? || no_declarations?
      resource_not_found!(:siren)
    elsif invalid_json? || !http_ok?
      unknown_provider_response!
    end
  end

  private

  def handle_provider_failures
    provider_unavailable! if http_unavailable?
    provider_internal_error! if dgfip_internal_error?
    temporary_error! if runtime_error?
  end

  def no_declarations?
    http_ok? && json_body['declarations'].blank?
  rescue JSON::ParserError
    false
  end

  def dgfip_internal_error?
    context.response.body.include?("Une erreur applicative s'est produite sur le serveur ADELIE.")
  end
end
