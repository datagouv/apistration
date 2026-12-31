require 'rails_helper'

RSpec.describe SecurityEvent::TelexSubscriber do
  let(:applicant) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:target) { { type: 'token', id: SecureRandom.uuid, datapass_id: '1234' } }

  before { allow(Sentry).to receive(:capture_exception) { |error| raise error } }

  after { Rails.event.clear_context }

  def emit(name = 'token.api_token.created', **)
    SecurityEvent.emit(name, target:, **)
  end

  it 'keeps the action of a member of an editor, a person too' do
    SecurityEvent.set_request_context(user: create(:user, :editor), true_user: nil)

    expect { emit }.to change(TelexEntry, :count).by(1)
    expect(TelexEntry.sole.author_role).to eq('editor')
  end

  it 'keeps a refused action, told apart from a successful one' do
    SecurityEvent.set_request_context(user: applicant, true_user: applicant)

    emit('token.api_token.shared_link_accessed', details: { outcome: 'denied', reason: 'expired' })
    emit('token.api_token.created')

    expect(TelexEntry.all.to_h { |entry| [entry.event_name, entry.denied?] }).to eq(
      'token.api_token.shared_link_accessed' => true, 'token.api_token.created' => false
    )
  end

  it 'keeps no automatic event: DataPass webhook, API client, nor visitor without account' do
    [SecurityEvent::DATAPASS_ACTOR, SecurityEvent::API_CLIENT_ACTOR, SecurityEvent::ANONYMOUS_ACTOR].each do |actor|
      expect { emit(actor:) }.not_to change(TelexEntry, :count)
    end
  end

  it 'keeps no import draft closed on its own when someone delegates the real habilitation' do
    actor = SecurityEvent.actor_for(applicant)

    expect {
      SecurityEvent.emit('delegation.editor.granted', target: { type: 'editor_delegation' }, actor:, details: { source: 'applicant' })
      SecurityEvent.emit('delegation.editor.revoked', target: { type: 'editor_delegation' }, actor:, details: { source: 'import_superseded' })
    }.to change { TelexEntry.pluck(:event_name) }.to(['delegation.editor.granted'])
  end

  it 'keeps neither sign-ins nor closed sessions' do
    actor = SecurityEvent.actor_for(applicant)

    expect {
      SecurityEvent.emit('auth.login.attempted', target: { type: 'user' }, actor:)
      SecurityEvent.emit('auth.session.closed', target: { type: 'user' }, actor:, details: { reason: 'idle_timeout' })
    }.not_to change(TelexEntry, :count)
  end

  it 'credits the admin, not the user, with an action made while impersonating' do
    SecurityEvent.set_request_context(user: applicant, true_user: admin)

    emit

    expect(TelexEntry.sole).to have_attributes(author_role: 'admin', author_email: admin.email, impersonated_email: applicant.email, details: {})
  end

  it 'shows an action on an editor token to the admins of both APIs, whichever site it was made from' do
    SecurityEvent.assign_namespace('particulier')

    SecurityEvent.emit('token.editor_token.revoked', target: { type: 'editor_token', id: SecureRandom.uuid }, actor: SecurityEvent.actor_for(create(:user, :editor)))

    expect(%w[entreprise particulier].map { |namespace| TelexEntry.visible_from(namespace).count }).to eq([1, 1])
  end

  it 'shows an action whose API is unknown to the admins of both' do
    emit(actor: SecurityEvent.actor_for(applicant))

    expect(%w[entreprise particulier].map { |namespace| TelexEntry.visible_from(namespace).count }).to eq([1, 1])
  end
end
