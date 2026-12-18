class Token::ExtendToken < ApplicationInteractor
  def call
    token.authorization_request.with_lock do
      token.lock!
      ensure_extendable!
      previous_expires_at = Time.zone.at(token.exp)
      extend_token!
      context.previous_expires_at = previous_expires_at
    end
  end

  private

  def ensure_extendable!
    context.fail!(message: 'Token can no longer be extended') unless TokenPolicy.new(context.user, token).extend?
  end

  def extend_token!
    token.extend_by!(context.lifetime_in_months)
    context.prolonged_token = token
    context.token_prolonged = true
  rescue ActiveRecord::RecordInvalid => e
    context.fail!(message: e.record.errors.full_messages.to_sentence)
  end

  def token = context.token
end
