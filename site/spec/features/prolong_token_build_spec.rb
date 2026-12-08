RSpec.describe 'follows the prolong token wizard' do
  subject(:go_to_prolong_token_start) do
    visit token_prolong_start_path(token_id: token.id)
  end

  let!(:authenticated_user) { create(:user) }
  let!(:non_authenticated_user) { create(:user, :demandeur) }
  let!(:exp) { 88.days.from_now.to_i }
  let!(:api) { 'entreprise' }

  let!(:authorization_request) do
    create(
      :authorization_request,
      :with_demandeur,
      demandeur: authenticated_user,
      api:,
      status: 'validated'
    )
  end

  let!(:token) do
    create(:token, authorization_request:, exp:, days_left_notification_sent: [30])
  end

  before do
    Timecop.freeze
  end

  after do
    Timecop.return
  end

  describe 'when user is not authenticated', app: :api_entreprise do
    it 'redirects to the login' do
      go_to_prolong_token_start
      expect(page).to have_current_path(api_particulier_login_path, ignore_query: true)
    end
  end

  describe 'when user is authenticated', app: :api_entreprise do
    subject(:fill_wizard) do
      go_to_prolong_token_start

      choose(in_charge_option)
      click_button('next_prolong_token_wizard')

      choose(project_purpose_option)
      click_button('next_prolong_token_wizard')

      choose(contact_metier_option) if api == 'entreprise'
      choose(contact_technique_option)
      click_button('next_prolong_token_wizard')
    end

    before do
      login_as(authenticated_user)
    end

    describe 'when the owner answers with the arrow keys', :js do
      it 'gives « Suivant » back once the arrows leave « Non, je ne suis plus en charge »' do
        visit token_prolong_build_path(token_id: token.id, id: 'owner')

        find_by_id('prolong_token_wizard_owner_still_in_charge', visible: :all).send_keys(:down, :down)

        expect(page).to have_button('Suivant', disabled: true)
        expect(page).to have_css('[role="status"]', text: 'vous devez la transférer à une autre personne')

        page.send_keys(:up, :up)

        expect(page).to have_checked_field('prolong_token_wizard_owner_still_in_charge', visible: :all)
        expect(page).to have_button('Suivant', disabled: false)
        expect(page).to have_no_text('vous devez la transférer à une autre personne')
      end
    end

    describe 'when contact_technique or contact_metier is not present' do
      let(:in_charge_option) { 'prolong_token_wizard_owner_still_in_charge' }
      let(:project_purpose_option) { 'prolong_token_wizard_project_purpose_true' }

      it 'does not allow to keep contacts' do
        go_to_prolong_token_start

        choose(in_charge_option)
        click_button('next_prolong_token_wizard')

        choose(project_purpose_option)
        click_button('next_prolong_token_wizard')

        expect(page).to have_no_css('#prolong_token_wizard_contact_metier_true')
        expect(page).to have_no_css('#prolong_token_wizard_contact_technique_true')

        expect(page).to have_css('#prolong_token_wizard_contact_metier_false')
        expect(page).to have_css('#prolong_token_wizard_contact_technique_false')
      end
    end

    describe 'when on api entreprise', app: :api_entreprise do
      let!(:authenticated_user) { create(:user, :demandeur, :contact_metier, :contact_technique) }

      let!(:authorization_request) do
        create(
          :authorization_request,
          :with_demandeur,
          :with_contact_metier,
          :with_contact_technique,
          demandeur: authenticated_user,
          contact_metier: authenticated_user,
          contact_technique: authenticated_user,
          api:,
          status: 'validated'
        )
      end

      def expect_answers_named_by(question, answer)
        within_fieldset(question) do
          expect(page).to have_field(answer)
        end
      end

      def expect_every_label_to_name_a_field
        page.all('label[for]').each do |label|
          expect(page).to have_field(id: label[:for])
        end
      end

      it 'names each group of answers after its question' do
        go_to_prolong_token_start
        expect_answers_named_by('Êtes-vous toujours en charge de la demande', 'Oui, je suis toujours en charge')
        expect_every_label_to_name_a_field

        click_button('next_prolong_token_wizard')
        expect_answers_named_by('Cette habilitation a été attribuée pour la finalité suivante', 'Non, le projet a changé.')
        expect_every_label_to_name_a_field

        click_button('next_prolong_token_wizard')
        expect_answers_named_by('Contact métier', 'A changé')
        expect_answers_named_by('Contact technique', 'A changé')
        expect_every_label_to_name_a_field
      end

      it 'titles each page after its step' do
        go_to_prolong_token_start
        expect(page).to have_title('Prolongation du jeton — Responsable de la demande — API Entreprise', exact: true)

        click_button('next_prolong_token_wizard')
        expect(page).to have_title('Prolongation du jeton — Vérification du projet — API Entreprise', exact: true)

        click_button('next_prolong_token_wizard')
        expect(page).to have_title('Prolongation du jeton — Vérification des contacts — API Entreprise', exact: true)

        click_button('next_prolong_token_wizard')
        expect(page).to have_title('Prolongation du jeton — Bilan et confirmation — API Entreprise', exact: true)
      end

      describe 'fills the wizard' do
        let(:in_charge_option) { 'prolong_token_wizard_owner_still_in_charge' }

        context 'when we valid all questions' do
          let(:project_purpose_option) { 'prolong_token_wizard_project_purpose_true' }
          let(:contact_metier_option) { 'prolong_token_wizard_contact_metier_true' }
          let(:contact_technique_option) { 'prolong_token_wizard_contact_technique_true' }

          it 'prolongs the token' do
            fill_wizard

            click_link('finished_prolong_token_wizard')

            expect(page).to have_text('Votre jeton a été prolongé')
            expect(token.reload.exp).to eq(18.months.from_now.to_i)
            expect(token.reload.days_left_notification_sent).to be_empty
          end

          it 'emits a prolongation by the applicant' do
            fill_wizard

            expect { click_link('finished_prolong_token_wizard') }.to emit_security_event('token.api_token.prolonged').with(
              actor: { email: authenticated_user.email, role: 'user' },
              target: { type: 'token', id: token.id },
              details: {
                source: 'applicant',
                datapass_id: authorization_request.external_id,
                expires_at: Time.zone.at(18.months.from_now.to_i)
              }
            )
          end

          it 'emits no prolongation when the applicant comes back to the last step' do
            fill_wizard
            click_link('finished_prolong_token_wizard')

            expect { visit token_prolong_finished_path(token_id: token.id) }.not_to emit_security_event('token.api_token.prolonged')
          end
        end

        context 'when at least one field has to be changed' do
          let(:project_purpose_option) { 'prolong_token_wizard_project_purpose_false' }
          let(:contact_metier_option) { 'prolong_token_wizard_contact_metier_false' }
          let(:contact_technique_option) { 'prolong_token_wizard_contact_technique_false' }

          it 'follows update path' do
            fill_wizard

            expect(page).to have_text('de la nature du projet (titre et description)')

            expect(token.reload.exp).to eq(exp)
          end
        end
      end
    end

    describe 'when on api particulier', app: :api_particulier do
      let!(:api) { 'particulier' }
      let!(:authenticated_user) { create(:user, :demandeur, :contact_technique) }

      let!(:authorization_request) do
        create(
          :authorization_request,
          :with_demandeur,
          :with_contact_technique,
          demandeur: authenticated_user,
          contact_technique: authenticated_user,
          api:,
          status: 'validated'
        )
      end

      it 'titles the page after its step on API Particulier' do
        go_to_prolong_token_start

        expect(page).to have_title('Prolongation du jeton — Responsable de la demande — API Particulier', exact: true)
      end

      describe 'fills the wizard' do
        let(:in_charge_option) { 'prolong_token_wizard_owner_still_in_charge' }

        context 'when we valid all questions' do
          let(:project_purpose_option) { 'prolong_token_wizard_project_purpose_true' }
          let(:contact_technique_option) { 'prolong_token_wizard_contact_technique_true' }

          it 'prolongs the token' do
            fill_wizard

            click_link('finished_prolong_token_wizard')

            expect(page).to have_text('Votre jeton a été prolongé')
            expect(page).to have_css('#prolonged_to_authorization_request')

            expect(token.reload.exp).to be_within(2.seconds).of(18.months.from_now.to_i)
          end
        end

        context 'when at least one field has to be changed' do
          let(:project_purpose_option) { 'prolong_token_wizard_project_purpose_false' }
          let(:contact_technique_option) { 'prolong_token_wizard_contact_technique_false' }

          it 'follows update path' do
            fill_wizard

            expect(page).to have_text('de la nature du projet (titre et description)')

            expect(token.reload.exp).to eq(exp)
          end
        end
      end
    end
  end
end
