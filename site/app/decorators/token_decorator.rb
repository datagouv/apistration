class TokenDecorator < ApplicationDecorator
  delegate_all

  def status
    return 'revoked' if blacklisted? && blacklisted_at.to_i < exp
    return 'expired' if expired?
    return 'revoked' if blacklisted?
    return 'revoked_later' if blacklisted_later?
    return 'new_token' unless used?

    'active'
  end

  def card_end_timestamp
    [exp, blacklisted_at&.to_i].compact.min
  end

  def card_status
    seconds_left = card_end_timestamp - Time.zone.now.to_i
    return banned_first? ? 'revoked' : 'expired' if seconds_left <= 0
    return 'revoked_later' if banned_first?
    return 'expiring_soon' if seconds_left < 30.days

    'active'
  end

  def card_end_kind
    card_status == 'revoked_later' ? 'revoked_later' : 'expiry'
  end

  private

  def banned_first?
    blacklisted_at.present? && blacklisted_at.to_i < exp
  end
end
