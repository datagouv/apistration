RSpec.describe EditorDelegation::Grant, type: :organizer do
  subject(:grant) { described_class.call(authorization_request:, editor_id: editor.id) }

  let(:applicant) { create(:user) }
  let(:authorization_request) { create(:authorization_request, :with_demandeur, demandeur: applicant, status: 'validated') }
  let(:editor) { create(:editor, :editor_tokens_ready) }

  before { SecurityEvent.set_request_context(user: applicant, true_user: applicant) }

  it 'emits a delegation granted by the applicant' do
    expect { grant }.to emit_security_event('delegation.editor.granted').with(
      actor: { email: applicant.email, role: 'user' },
      target: { type: 'editor_delegation', id: kind_of(String), datapass_id: authorization_request.external_id, editor_name: editor.name },
      details: { source: 'applicant', editor_id: editor.id, datapass_id: authorization_request.external_id }
    )
  end

  context 'when the demande is revoked' do
    before { authorization_request.revoke! }

    it 'emits no delegation granted' do
      expect { grant }.not_to emit_security_event('delegation.editor.granted')
    end
  end

  context 'when the editor already holds an active delegation on the habilitation' do
    before { create(:editor_delegation, editor:, authorization_request:) }

    it 'refuses with a readable message instead of the database error' do
      expect(grant).to be_failure
      expect(grant.message).to eq('Cet éditeur a déjà une délégation active sur cette habilitation.')
    end
  end

  context 'when the editor holds an imported draft for the same SIRET and API' do
    let(:campaign) { create(:editor_delegation_campaign, editor:, api: 'entreprise', datapass_form_uid: 'api-entreprise-marches-publics') }
    let!(:import) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: authorization_request.siret) }
    let!(:imported_delegation) { create(:editor_delegation, editor:, authorization_request: import.authorization_request, created_via: 'editor_delegation_import') }

    it 'ends the delegation of the draft and marks it replaced, attributed to the applicant' do
      expect { grant }.to emit_security_event('delegation.editor.revoked').with(
        actor: { email: applicant.email, role: 'user' },
        details: { source: 'import_superseded', editor_id: editor.id }
      )

      expect(import.reload).to be_superseded
      expect(imported_delegation.reload.revoked_at).to be_present
      expect(grant.delegation.reload.revoked_at).to be_nil
    end
  end
end
