RSpec.describe 'Editor: authorization requests', app: :api_entreprise do
  let(:user) { create(:user, editor:) }
  let(:editor) { create(:editor, copy_token:, form_uids: %w[form1 form2]) }
  let(:copy_token) { false }

  before do
    login_as(user)
  end

  describe 'index' do
    let!(:valid_authorization_requests) do
      [
        create(:authorization_request, :validated, :with_multiple_tokens_one_valid, api: 'entreprise', demarche: 'form1'),
        create(:authorization_request, :validated, api: 'entreprise', demarche: 'form2')
      ]
    end

    let!(:invalid_authorization_requests) do
      [
        create(:authorization_request, :validated, api: 'entreprise', demarche: 'wrong_form'),
        create(:authorization_request, :validated, api: 'particulier', demarche: 'form1'),
        create(:authorization_request, api: 'entreprise', demarche: 'form1')
      ]
    end

    it 'displays authorization requests linked to editor with token status' do
      visit editor_authorization_requests_path

      expect(page).to have_css('.authorization-request', count: 2)

      expect(page).to have_css('#' << dom_id(valid_authorization_requests[0]))
      expect(page).to have_css('#' << dom_id(valid_authorization_requests[1]))

      expect(page).to have_text('Nouveau jeton à utiliser')
    end

    it 'opens no new tab exposing window.opener' do
      visit editor_authorization_requests_path

      expect(page).not_to expose_window_opener
    end

    it 'displays the SIRET alone when the organization has no INSEE payload yet' do
      authorization_request = valid_authorization_requests.first
      create(:organization, siret: authorization_request.siret, insee_payload: {})

      visit editor_authorization_requests_path

      within "##{dom_id(authorization_request)} .authorization_request-siret" do
        expect(page).to have_link(authorization_request.siret)
        expect(page).to have_no_text("(#{authorization_request.siret})")
      end
    end

    describe 'copy token behaviour' do
      context 'when editor has no copy token' do
        let(:copy_token) { false }

        it 'does not have copy token button' do
          visit editor_authorization_requests_path

          expect(page).to have_css('.authorization-request', count: 2)
          expect(page).to have_no_css('.copy-token')
          expect(page.html).not_to include(valid_authorization_requests.first.latest_active_token.rehash)
        end

        it 'emits no token reveal' do
          expect { visit editor_authorization_requests_path }.not_to emit_security_event('token.api_token.revealed')
        end
      end

      context 'when editor can copy token' do
        let(:copy_token) { true }

        it 'has a button to copy token' do
          visit editor_authorization_requests_path

          expect(page).to have_css('.copy-token', count: 2)
          expect(page.html).to include(valid_authorization_requests.first.latest_active_token.rehash)
        end

        it 'lists an authorization request without token next to the others' do
          create(:authorization_request, :validated, api: 'entreprise', demarche: 'form1', tokens: [])

          visit editor_authorization_requests_path

          expect(page).to have_css('.authorization-request', count: 3)
          expect(page).to have_css('.copy-token', count: 2)
        end

        it 'emits one reveal of every token listed on the page' do
          expect { visit editor_authorization_requests_path }.to emit_security_event('token.api_token.revealed').with(
            actor: { email: user.email, role: 'editor', editor_name: editor.name },
            target: { type: 'token', id: nil },
            details: {
              surface: 'editor_list',
              jtis: match_array(valid_authorization_requests.map { |authorization_request| authorization_request.latest_active_token.id }),
              datapass_ids: match_array(valid_authorization_requests.map(&:external_id)),
              count: 2,
              editor_id: editor.id,
              editor_name: editor.name
            }
          )
        end

        it 'emits the reveal of the token the page copies, the most recent active one, none for a demande without active token' do
          authorization_request = valid_authorization_requests.second
          recent_token = create(:token, authorization_request:, name: 'Récent', created_at: 1.minute.from_now)
          create(:authorization_request, :validated, api: 'entreprise', demarche: 'form1', tokens: [create(:token, :blacklisted)])

          events = SecurityEventRecorder.new.record { visit editor_authorization_requests_path }
          reveal = events.find { |event| event[:event] == 'token.api_token.revealed' }

          expect(reveal[:details][:jtis]).to include(recent_token.id)
          expect(reveal[:details][:count]).to eq(2)
        end
      end
    end

    describe 'csv download' do
      let!(:authorization_request_with_external_id) do
        create(:authorization_request, :validated, api: 'entreprise', demarche: 'form1', intitule: 'Intitule', external_id: 'test123')
      end

      it 'has a download button' do
        visit editor_authorization_requests_path

        expect(page).to have_link('Télécharger les demandes validées en CSV')
      end

      it 'includes the correct data in the csv' do
        visit editor_authorization_requests_path(format: :csv)

        csv_content = page.body
        csv_rows = CSV.parse(csv_content, headers: true)

        test_row = csv_rows.find { |row| row['datapass_id'] == 'test123' }

        expect(test_row).to be_present
        expect(test_row['intitule']).to eq('Intitule')
      end

      it 'neutralizes formulas injected in requester fields' do
        authorization_request_with_external_id.update!(intitule: '=HYPERLINK("http://evil.test")')

        visit editor_authorization_requests_path(format: :csv)

        test_row = CSV.parse(page.body, headers: true).find { |row| row['datapass_id'] == 'test123' }

        expect(test_row['intitule']).to eq(%('=HYPERLINK("http://evil.test")))
      end
    end
  end

  describe 'search' do
    subject(:search) do
      visit editor_authorization_requests_path

      fill_in 'search_main_input', with: valid_authorization_request.demandeur.email

      click_on 'Rechercher'
    end

    let!(:valid_authorization_request) { create(:authorization_request, :validated, :with_demandeur, api: 'entreprise', demarche: 'form1') }
    let!(:invalid_authorization_request) { create(:authorization_request, :validated, :with_demandeur, api: 'entreprise', demarche: 'form1') }

    it 'displays the valid authorization request' do
      search

      expect(page).to have_css('.authorization-request', count: 1)
      expect(page).to have_text(valid_authorization_request.demandeur.email)
    end
  end
end
