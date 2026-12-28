class Admin::Tokens::CreateToken < ApplicationInteractor
  def call
    authorization_request.with_lock do
      context.fail!(message: "La demande n'est plus validée, ou est suspendue : il n'est pas possible d'y créer de jeton") unless authorization_request.eligible_for_token_creation?

      context.token = context.created_token = build_token
      save_token
    end
  end

  private

  def token = context.token

  def save_token
    return if token.save(context: :manual_creation)

    context.fail!(message: token.errors.full_messages.to_sentence)
  end

  def build_token
    authorization_request.tokens.new(
      Token.default_create_params.merge(
        exp: context.exp,
        scopes: authorization_request.scopes,
        allowed_ips_text: context.allowed_ips_text
      )
    )
  end

  def authorization_request
    context.authorization_request
  end
end
