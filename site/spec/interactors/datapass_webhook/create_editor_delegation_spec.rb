RSpec.describe DatapassWebhook::CreateEditorDelegation do
  subject(:result) { described_class.call(event:, authorization_request:) }

  let(:event) { 'approve' }
  let(:authorization_request) { create(:authorization_request, demarche: 'umad-editor') }
  let!(:editor) { create(:editor, form_uids: %w[umad-editor]) }

  it 'creates a delegation attributed to datapass_auto, even for an editor with delegations disabled' do
    expect { result }.to change(EditorDelegation, :count).by(1)

    expect(result).to be_success
    expect(result.delegation).to be_datapass_auto
    expect(result.delegation.editor).to eq(editor)
    expect(result.delegation.authorization_request).to eq(authorization_request)
  end

  it 'emits a delegation granted by the DataPass webhook' do
    expect { result }.to emit_security_event('delegation.editor.granted').with(
      target: { type: 'editor_delegation', id: kind_of(String), datapass_id: authorization_request.external_id, editor_name: editor.name },
      details: { source: 'datapass_webhook', editor_id: editor.id, datapass_id: authorization_request.external_id }
    )
  end

  context 'when the event is not a validation' do
    let(:event) { 'refuse' }

    it 'does not create a delegation' do
      expect { result }.not_to change(EditorDelegation, :count)
      expect(result).to be_success
    end
  end

  context 'when no editor matches the demarche' do
    let(:authorization_request) { create(:authorization_request, demarche: 'entreprise-classique') }

    it 'does not create a delegation' do
      expect { result }.not_to change(EditorDelegation, :count)
      expect(result).to be_success
    end
  end

  context 'when an active delegation already exists' do
    before { create(:editor_delegation, editor:, authorization_request:) }

    it 'does not create a duplicate' do
      expect { result }.not_to change(EditorDelegation, :count)
      expect(result).to be_success
    end

    it 'emits no delegation granted' do
      expect { result }.not_to emit_security_event('delegation.editor.granted')
    end
  end

  context 'when the editor already holds an imported draft for the same SIRET and API' do
    let(:campaign) { create(:editor_delegation_campaign, editor:, api: 'entreprise', datapass_form_uid: 'api-entreprise-marches-publics') }
    let!(:import) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: authorization_request.siret) }
    let!(:imported_delegation) { create(:editor_delegation, editor:, authorization_request: import.authorization_request, created_via: 'editor_delegation_import') }
    let!(:other_api_import) { create(:editor_delegation_request, editor_delegation_campaign: create(:editor_delegation_campaign, editor:), siret: authorization_request.siret) }
    let!(:other_api_delegation) { create(:editor_delegation, editor:, authorization_request: other_api_import.authorization_request) }

    it 'ends the delegation of the draft and marks it replaced, so the editor keeps a single delegation for that SIRET and API' do
      result

      expect(import.reload).to be_superseded
      expect(imported_delegation.reload.revoked_at).to be_present
      expect(EditorDelegation.active.joins(:authorization_request).where(editor:, authorization_requests: { siret: authorization_request.siret, api: 'entreprise' })).to eq([result.delegation])
    end

    it 'leaves the imported draft of another API untouched' do
      result

      expect(other_api_import.reload).not_to be_superseded
      expect(other_api_delegation.reload.revoked_at).to be_nil
    end

    it 'emits the end of the imported delegation' do
      expect { result }.to emit_security_event('delegation.editor.revoked').with(
        details: { source: 'import_superseded', editor_id: editor.id }
      )
    end
  end

  context 'when another editor holds an imported draft for the same SIRET' do
    let(:other_editor) { create(:editor, name: 'Other editor') }
    let!(:import) { create(:editor_delegation_request, editor_delegation_campaign: create(:editor_delegation_campaign, editor: other_editor, api: 'entreprise', datapass_form_uid: 'api-entreprise-marches-publics'), siret: authorization_request.siret) }
    let!(:imported_delegation) { create(:editor_delegation, editor: other_editor, authorization_request: import.authorization_request) }

    it 'leaves that draft and its delegation untouched' do
      result

      expect(import.reload).not_to be_superseded
      expect(imported_delegation.reload.revoked_at).to be_nil
    end
  end

  context 'when the authorization request comes from an editor delegation request' do
    let(:authorization_request) { create(:authorization_request, demarche: 'api-entreprise-marches-publics') }
    let(:use_case_editor) { create(:editor, form_uids: []) }

    before { create(:editor_delegation_request, authorization_request:, editor_delegation_campaign: create(:editor_delegation_campaign, editor: use_case_editor)) }

    it 'delegates to the editor of the campaign' do
      expect(result.delegation.editor).to eq(use_case_editor)
    end

    context 'when the import already opened the delegation' do
      let!(:delegation) { create(:editor_delegation, editor: use_case_editor, authorization_request:, created_via: 'editor_delegation_import') }

      it 'keeps it' do
        expect { result }.not_to change(EditorDelegation, :count)

        expect(result.delegation).to eq(delegation)
      end
    end
  end
end
