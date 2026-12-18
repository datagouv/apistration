RSpec.describe Admin::EditorDelegationCampaigns::Import, type: :organizer do
  subject(:result) { described_class.call(editor_delegation_campaign: campaign, rows:, admin:, namespace: 'particulier') }

  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:editor) }
  let(:campaign) { create(:editor_delegation_campaign, editor:) }
  let(:siret) { '21750001600019' }
  let(:other_siret) { '13002526500013' }
  let(:rows) { [{ 'siret' => siret, 'contact_email' => 'Directrice@Creche.fr', 'delegue_protection_donnees_email' => 'dpo@creche.fr' }] }

  before do
    stub_datapass_referential
    stub_insee_sirene_open_etablissements
  end

  context 'when INSEE says an establishment of the file is closed or does not know it' do
    let(:unknown_siret) { '21310555400017' }
    let(:rows) do
      [
        { 'siret' => siret, 'contact_email' => 'directrice@creche.fr' },
        { 'siret' => other_siret, 'contact_email' => 'directrice@creche.fr' },
        { 'siret' => unknown_siret, 'contact_email' => 'directrice@creche.fr' }
      ]
    end

    before do
      stub_insee_sirene_closed_etablissement(other_siret, closed_on: '2025-03-31')
      stub_insee_sirene_etablissement(unknown_siret, status: 404, payload: insee_sirene_api_not_found_payload)
    end

    it 'creates no request for them, and names them in the report' do
      expect(result).to be_success

      expect(EditorDelegationRequest.pluck(:siret)).to eq([siret])
      expect(result.analysis.rows.map { |row| [row.siret, row.status, row.reason] }).to include([other_siret, 'closed', 'closed_establishment'], [unknown_siret, 'closed', 'unknown_to_insee'])
      expect(result.report['closed']).to contain_exactly(
        { 'siret' => other_siret, 'name' => 'DIRECTION INTERMINISTERIELLE DU NUMERIQUE', 'closed_on' => '2025-03-31', 'reason' => 'closed_establishment', 'already_in_campaign' => false },
        { 'siret' => unknown_siret, 'name' => nil, 'closed_on' => nil, 'reason' => 'unknown_to_insee', 'already_in_campaign' => false }
      )
    end
  end

  context 'when an establishment already in the campaign closed since its import' do
    let!(:imported) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: other_siret, contact_email: 'directrice@creche.fr') }
    let(:rows) { [{ 'siret' => other_siret, 'contact_email' => 'autre@creche.fr' }] }

    before { stub_insee_sirene_closed_etablissement(other_siret, closed_on: '2025-03-31') }

    it 'keeps its draft, and names it in the report among the closed ones' do
      expect(result.report['closed']).to contain_exactly(hash_including('siret' => other_siret, 'reason' => 'closed_establishment', 'already_in_campaign' => true))
      expect(imported.reload.contact_email).to eq('autre@creche.fr')
    end
  end

  context 'when INSEE does not answer for an establishment of the file' do
    let(:rows) { [{ 'siret' => siret, 'contact_email' => 'directrice@creche.fr' }, { 'siret' => other_siret, 'contact_email' => 'directrice@creche.fr' }] }

    before { stub_insee_sirene_etablissement(other_siret, status: 503, payload: {}) }

    it 'creates nothing, so that the job retries the whole import later' do
      expect { result }.to raise_error(Faraday::ServerError)

      expect(EditorDelegationRequest.count).to eq(0)
    end
  end

  context 'with a valid file' do
    let(:rows) do
      [
        { 'siret' => siret, 'contact_email' => 'directrice@creche.fr' },
        { 'siret' => "130\u202F025\u00A0265 00013", 'contact_email' => 'directrice@creche.fr', 'contact_metier_email' => 'metier@creche.fr' }
      ]
    end

    it 'creates, per SIRET, a draft authorization request delegated to the editor, usable before any signature' do
      expect(result).to be_success

      request = EditorDelegationRequest.find_by!(siret: other_siret)
      expect(request.authorization_request).to have_attributes(
        status: 'draft',
        external_id: nil,
        api: 'particulier',
        demarche: 'api-particulier-tarification-eaje',
        intitule: 'Tarification EAJE',
        scopes: %w[cnav_participation_familiale_eaje_allocataires cnav_participation_familiale_eaje_enfants]
      )
      expect(request.authorization_request.editor_delegations.active.sole.editor).to eq(editor)
      expect(request.contact_metier_email).to eq('metier@creche.fr')
      expect(EditorDelegationRequest.where(editor_delegation_campaign: campaign).count).to eq(2)
    end

    it 'emits a delegation grant per SIRET, by the admin, from the import' do
      grants = SecurityEventRecorder.new.record { result }.select { |event| event[:event] == 'delegation.editor.granted' }

      expect(grants.size).to eq(2)
      expect(grants.pluck(:target).pluck(:id).uniq.size).to eq(2)
      expect(grants).to all(include(actor: hash_including(email: admin.email, role: 'admin'), details: hash_including(source: 'admin_import', editor_id: editor.id)))
    end

    it 'records an admin activity with the import report' do
      result

      expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_imported', entity: campaign, after_attributes: hash_including('create' => 2, 'created' => 2))
    end
  end

  context 'with rows to reject' do
    let(:rows) do
      [
        { 'siret' => '21750001600018', 'contact_email' => 'a@creche.fr' },
        { 'siret' => siret, 'contact_email' => nil },
        { 'siret' => other_siret, 'contact_email' => 'a@creche.fr' },
        { 'siret' => other_siret, 'contact_email' => 'b@creche.fr' }
      ]
    end

    it 'rejects a malformed SIRET and a row without contact email with their reason, keeps the first of duplicates, and creates only the valid row' do
      expect(result).to be_success

      expect(result.analysis.rows.map { |row| [row.line, row.status, row.reason] }).to eq(
        [[2, 'rejected', 'invalid_siret'], [3, 'rejected', 'missing_contact_email'], [4, 'create', nil], [5, 'duplicate', nil]]
      )
      expect(EditorDelegationRequest.pluck(:siret, :contact_email)).to eq([[other_siret, 'a@creche.fr']])
    end
  end

  context 'when an establishment of the campaign got replaced by its own habilitation' do
    let!(:superseded) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret:, contact_email: 'directrice@creche.fr', superseded_at: 1.day.ago) }
    let(:rows) { [{ 'siret' => siret, 'contact_email' => 'autre@creche.fr' }] }

    it 'leaves it out of the import, as an existing habilitation' do
      expect(result.analysis.rows.map { |row| [row.status, row.reason] }).to eq([%w[existing_authorization superseded]])
      expect(result.analysis.batch_sizes).to eq({})
      expect(superseded.reload.contact_email).to eq('directrice@creche.fr')
    end
  end

  context 'with a La Poste establishment, whose SIRET fails the Luhn key, and a malformed contact email' do
    let(:rows) do
      [
        { 'siret' => '35600000000001', 'contact_email' => 'bureau@laposte.fr' },
        { 'siret' => '35600000000002', 'contact_email' => 'bureau@laposte.fr' },
        { 'siret' => other_siret, 'contact_email' => 'directrice.creche.fr' }
      ]
    end

    it 'accepts the La Poste SIRET, rejects one breaking the La Poste rule and rejects the malformed email' do
      expect(result.analysis.rows.map { |row| [row.line, row.status, row.reason] }).to eq(
        [[2, 'create', nil], [3, 'rejected', 'invalid_siret'], [4, 'rejected', 'invalid_contact_email']]
      )
      expect(EditorDelegationRequest.pluck(:siret)).to eq(['35600000000001'])
    end
  end

  context 'with the all-zero placeholder SIRET' do
    let(:rows) { [{ 'siret' => '00000000000000', 'contact_email' => 'a@creche.fr' }] }

    it 'rejects it as an invalid SIRET, since it names no establishment' do
      expect(result.analysis.rows.sole).to have_attributes(status: 'rejected', reason: 'invalid_siret')
      expect(EditorDelegation.count).to eq(0)
    end
  end

  context 'with an unknown column' do
    let(:rows) { [{ 'siret' => siret, 'contact_email' => 'a@creche.fr', 'contact_metier_mail' => 'typo@creche.fr' }] }

    it 'refuses the whole file, naming the column, and creates nothing' do
      expect(result).to be_failure
      expect(result.message).to include('contact_metier_mail')
      expect(EditorDelegation.count).to eq(0)
    end
  end

  context 'when the editor already has an active delegation on the SIRET' do
    before do
      authorization_request = create(:authorization_request, :validated, siret:, api: 'entreprise', demarche: 'api-entreprise-marches-publics')
      create(:editor_delegation, editor:, authorization_request:)
    end

    it 'reports an existing habilitation and creates nothing, since siade would refuse calls as ambiguous' do
      expect(result.analysis.rows.sole).to have_attributes(status: 'existing_authorization', reason: 'active_delegation')
      expect(EditorDelegationRequest.count).to eq(0)
    end
  end

  context 'when the client already has a habilitation for the use case' do
    before { create(:authorization_request, :validated, siret:, api: 'particulier', demarche: 'api-particulier-abelium-petite-enfance') }

    it 'reports an existing habilitation and creates nothing' do
      expect(result.analysis.rows.sole).to have_attributes(status: 'existing_authorization', reason: 'authorization_for_use_case')
      expect(EditorDelegationRequest.count).to eq(0)
    end

    it 'reports a second row of the SIRET as a duplicate, without the reason of the first' do
      rows << { 'siret' => siret, 'contact_email' => 'autre@creche.fr' }

      expect(result.analysis.rows.last).to have_attributes(status: 'duplicate', reason: nil)
    end
  end

  context 'when the client habilitation for the use case still carries the former Mairistem formulaire uid' do
    let(:campaign) { build(:editor_delegation_campaign, editor:, datapass_form_uid: 'api-particulier-jvs-mairistem').tap { |campaign| campaign.save!(validate: false) } }

    before { create(:authorization_request, :validated, siret:, api: 'particulier', demarche: 'api-particulier-jvs-parascol') }

    it 'reports an existing habilitation, since DataPass only renamed the formulaire' do
      expect(result.analysis.rows.sole).to have_attributes(status: 'existing_authorization', reason: 'authorization_for_use_case')
    end
  end

  context 'when the client habilitation for the use case is archived' do
    before { create(:authorization_request, siret:, api: 'particulier', status: 'archived', demarche: 'api-particulier-tarification-eaje') }

    it 'creates the request' do
      expect { result }.to change(EditorDelegationRequest, :count).by(1)
    end
  end

  context 'when another campaign of the editor runs on the same formulaire, for another client' do
    let(:other_campaign) { create(:editor_delegation_campaign, editor:, name: 'VYV') }

    before { described_class.call(editor_delegation_campaign: other_campaign, rows: [{ 'siret' => other_siret, 'contact_email' => 'vyv@creche.fr' }], admin:, namespace: 'particulier') }

    it 'reports a SIRET already imported there as an existing habilitation and grants no second delegation' do
      rows << { 'siret' => other_siret, 'contact_email' => 'directrice@creche.fr' }

      expect(result.analysis.rows.map { |row| [row.siret, row.status, row.reason] }).to eq([[siret, 'create', nil], [other_siret, 'existing_authorization', 'active_delegation']])
      expect(EditorDelegationRequest.where(siret: other_siret).sole.editor_delegation_campaign).to eq(other_campaign)
      expect(EditorDelegation.where(editor:).count).to eq(2)
    end

    it 'reimports its own file without flagging the establishments of the other campaign as absent' do
      result
      reimport = Timecop.travel(1.minute.from_now) { described_class.call(editor_delegation_campaign: campaign, rows:, admin:, namespace: 'particulier') }

      expect(reimport.analysis.absent_requests).to be_empty
      expect(other_campaign.reload.editor_delegation_requests.sole).not_to be_absent_from_last_import
    end
  end

  context 'when reimporting a new version of the file' do
    let!(:pending) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret:, contact_email: 'old@creche.fr', imported_at: 1.day.ago) }
    let!(:submitted) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: other_siret, contact_email: 'kept@creche.fr', submitted_at: 1.hour.ago, imported_at: 1.day.ago) }
    let!(:absent) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '35600000000048', imported_at: 1.day.ago) }
    let(:rows) do
      [
        { 'siret' => siret, 'contact_email' => 'new@creche.fr', 'delegue_protection_donnees_email' => 'dpo@creche.fr' },
        { 'siret' => other_siret, 'contact_email' => 'other@creche.fr' }
      ]
    end

    it 'updates the contacts of requests not submitted yet and leaves submitted ones as they are' do
      expect(result).to be_success

      expect(pending.reload).to have_attributes(contact_email: 'new@creche.fr', delegue_protection_donnees_email: 'dpo@creche.fr')
      expect(submitted.reload.contact_email).to eq('kept@creche.fr')
      expect(EditorDelegation.count).to eq(0)
    end

    it 'keeps as present a SIRET of the file whose row is rejected' do
      rows.first['contact_email'] = 'not an email'

      expect(result.analysis.absent_requests).to eq([absent])
      expect(pending.reload).not_to be_absent_from_last_import
    end

    it 'flags the SIRET missing from the new file and keeps its request' do
      expect(result.analysis.absent_requests).to eq([absent])
      expect(absent.reload).to be_absent_from_last_import
      expect(pending.reload).not_to be_absent_from_last_import
    end
  end
end
