class Token < ApplicationRecord
  belongs_to :authorization_request, foreign_key: 'authorization_request_model_id', inverse_of: :tokens

  delegate :scopes, to: :authorization_request

  def siret
    authorization_request.try(:siret)
  end

  def allowed_ips_as_strings
    return [] unless has_attribute?(:allowed_ips)

    allowed_ips.map(&:cidr)
  end

  def blacklisted?
    blacklisted_at.present? &&
      blacklisted_at < Time.zone.now
  end

  def to_jwt_user_attributes
    {
      uid: id,
      jti: id,
      scopes:,
      iat:,
      exp:,
      siret:,
      blacklisted_at:,
      authorization_request_suspended: authorization_request&.suspended?
    }
  end
end
