class EditorToken < ApplicationRecord
  belongs_to :editor

  def blacklisted?
    blacklisted_at.present? && blacklisted_at < Time.zone.now
  end

  def allowed_ips_as_strings
    allowed_ips.map(&:cidr)
  end

  def to_jwt_user_attributes
    {
      uid: id,
      jti: id,
      scopes: [],
      iat:,
      exp:,
      blacklisted: blacklisted?,
      editor_id:,
      editor_name: editor.name,
      editor_siret: editor.siret.presence,
      editor_token_allowed_ips: allowed_ips_as_strings,
      editor_allowed_ips: editor.allowed_ips
    }
  end
end
