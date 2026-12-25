class APIEntreprise::AuthorizationRequestMailerPreview < ActionMailer::Preview
  %w[
    demande_recue
    embarquement_modifications_demandees
    embarquement_demande_refusee
    demande_validee
  ].each do |method|
    define_method(method) do
      APIEntreprise::AuthorizationRequestMailer.send(method, { to:, cc:, authorization_request:, update: false })
    end

    define_method("update_#{method}") do
      APIEntreprise::AuthorizationRequestMailer.send(method, { to:, cc:, authorization_request:, update: true })
    end
  end

  def jeton_disponible
    APIEntreprise::AuthorizationRequestMailer.jeton_disponible({ to:, cc:, authorization_request: })
  end

  %w[
    delegation_editeur_demande_recue
    delegation_editeur_demande_refusee
  ].each do |method|
    send('define_method', method) do
      APIEntreprise::AuthorizationRequestMailer.send(method, { to:, cc:, authorization_request: editor_delegation_request_authorization_request })
    end
  end

  private

  def to
    'example@fake.com'
  end

  def cc; end

  def authorization_request
    AuthorizationRequest.with_tokens_for('entreprise').first
  end

  def editor_delegation_request_authorization_request
    AuthorizationRequest.joins(:editor_delegation_request).order(Arel.sql('last_update DESC NULLS LAST')).first
  end
end
