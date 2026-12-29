class Admin::AuthorizationRequests::BanChosenTokens < ApplicationInteractor
  def call
    tokens = context.authorization_request.reusable_tokens.where(id: context.token_ids_to_ban).to_a
    tokens.each { |token| ban(token) }

    context.banned_jtis = tokens.map(&:id)
  end

  private

  def ban(token)
    result = Admin::Tokens::Ban.call(
      token:,
      blacklisted_at: Time.zone.now,
      admin: context.admin,
      namespace: context.namespace,
      without_ban_email: !context.notify_contacts
    )

    context.fail!(message: "Le jeton « #{token.name} » n'a pas pu être banni : l'habilitation reste suspendue") if result.failure?
  end
end
