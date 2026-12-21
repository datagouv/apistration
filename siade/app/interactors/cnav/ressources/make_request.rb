class CNAV::Ressources::MakeRequest < MakeRequest::Post
  include CNAV::GatewayRequest
  include CivilityMockingParams

  protected

  def request_uri
    super.tap { |uri| uri.query = URI.encode_www_form(identity_params) }
  end

  def request_params
    {}
  end
end
