RSpec.describe 'Admin: users', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }

  before do
    login_as(admin)
  end

  describe 'impersonification' do
    subject(:impersonate) do
      visit admin_users_path

      click_on dom_id(user, :impersonate)
    end

    let!(:user) { create(:user) }

    it 'redirects to user\'s account as the user, with a warning' do
      impersonate

      expect(page).to have_text("connecté en tant que #{user.email}")
      expect(page).to have_current_path(authorization_requests_path)
    end

    it 'records the impersonation activity' do
      expect { impersonate }.to change(AdminActivity, :count).by(1)

      expect(AdminActivity.last).to have_attributes(
        name: 'impersonation_started',
        admin:,
        namespace: 'entreprise',
        entity: user
      )
    end

    it 'records the impersonation stop on the impersonated user' do
      impersonate

      expect { click_on 'stop_impersonate' }.to change(AdminActivity, :count).by(1)

      expect(AdminActivity.find_by(name: 'impersonation_stopped')).to have_attributes(
        admin:,
        namespace: 'entreprise',
        entity: user
      )
    end

    it 'records nothing and redirects to the users list when the admin impersonates nobody' do
      visit admin_users_path

      expect { page.driver.post(stop_impersonating_admin_users_path) }.not_to change(AdminActivity, :count)

      expect(page.driver.response.location).to eq(admin_users_url(host: page.driver.request.host))
    end

    it 'names the admin as actor when switching from another impersonation' do
      other_user = create(:user)
      impersonate
      visit admin_users_path

      expect { click_on dom_id(other_user, :impersonate) }.to emit_security_event('auth.impersonation.started').with(
        actor: { email: admin.email, role: 'admin' },
        target: { type: 'user', id: other_user.id, email: other_user.email }
      )
    end

    it 'emits an impersonation stopped by the admin, not by the impersonated user' do
      impersonate

      expect { click_on 'stop_impersonate' }.to emit_security_event('auth.impersonation.stopped').with(
        actor: { email: admin.email, role: 'admin' },
        target: { type: 'user', id: user.id, email: user.email }
      )
    end

    it 'emits no impersonation stopped when the admin impersonates nobody' do
      visit admin_users_path

      expect { page.driver.post(stop_impersonating_admin_users_path) }.not_to emit_security_event('auth.impersonation.stopped')
    end

    it 'emits an impersonation started by the admin on the user' do
      expect { impersonate }.to emit_security_event('auth.impersonation.started').with(
        actor: { email: admin.email, role: 'admin' },
        target: { type: 'user', id: user.id, email: user.email }
      )
    end
  end

  describe 'search' do
    subject(:search) do
      visit admin_users_path

      fill_in 'search_main_input', with: valid_user.email

      click_on 'Rechercher'
    end

    let!(:valid_user) { create(:user) }
    let!(:invalid_user) { create(:user) }

    it 'displays the valid user' do
      search

      expect(page).to have_css('.user', count: 1)
      expect(page).to have_text(valid_user.email)
      expect(page).to have_no_text(invalid_user.email)
    end
  end

  describe 'habilitations' do
    it 'links each habilitation to its admin page' do
      authorization_request = create(:authorization_request, :with_demandeur, api: 'entreprise')

      visit admin_users_path
      click_on "DataPass ##{authorization_request.external_id}"

      expect(page).to have_current_path(admin_authorization_request_path(authorization_request))
    end

    it 'names a draft not yet filed on DataPass in its link' do
      authorization_request = create(:authorization_request, :with_demandeur, :without_external_id,
        status: 'draft', api: 'entreprise', intitule: 'Omnikles en cours')

      visit admin_users_path

      within("##{dom_id(authorization_request.demandeur)} .user-datapass") do
        expect(page).to have_link('Omnikles en cours (pas encore sur DataPass)', href: admin_authorization_request_path(authorization_request))
      end
    end
  end

  describe 'organizations' do
    let!(:authorization_request) { create(:authorization_request, :with_demandeur) }

    it 'opens no new tab exposing window.opener' do
      visit admin_users_path

      expect(page).not_to expose_window_opener
    end

    it 'opens the annuaire-entreprises link without exposing window.opener' do
      visit admin_users_path

      within("##{dom_id(authorization_request.demandeur)} .user-organizations") do
        expect(page).to have_css(
          "a[href='https://annuaire-entreprises.data.gouv.fr/etablissement/#{authorization_request.siret}'][target='_blank'][rel='noopener noreferrer']"
        )
      end
    end
  end

  describe 'adding an editor to a specific user' do
    subject(:add_editor) do
      visit admin_users_path

      click_on dom_id(user, :edit)

      select editor.name, from: 'user_editor_id'

      click_on 'submit'
    end

    let!(:user) { create(:user, editor: nil) }
    let!(:editor) { create(:editor) }

    it 'adds the editor to the user' do
      add_editor

      expect(user.reload.editor).to eq(editor)
      expect(page).to have_css('.fr-alert.fr-alert--success')
    end
  end

  describe 'provider behavior' do
    let!(:user_with_providers) { create(:user, provider_uids: %w[insee dgfip]) }
    let!(:user_without_providers) { create(:user, provider_uids: %w[]) }

    describe 'display in users list' do
      it 'displays associated providers for each user' do
        visit admin_users_path

        within("##{dom_id(user_with_providers)}") do
          within('.user-providers') do
            expect(page).to have_text('INSEE')
            expect(page).to have_text('DGFIP')
          end
        end

        within("##{dom_id(user_without_providers)}") do
          within('.user-providers') do
            expect(page).to have_no_text('INSEE')
            expect(page).to have_no_text('DGFIP')
          end
        end
      end
    end

    describe 'updating user provider associations' do
      subject(:add_provider_to_user) do
        visit admin_users_path

        click_on dom_id(user, :edit)

        check 'user_provider_uid_dgfip'

        click_on 'submit'
      end

      let!(:user) { create(:user, provider_uids: ['insee']) }

      it 'records the update activity' do
        expect { add_provider_to_user }.to change(AdminActivity, :count).by(1)

        expect(AdminActivity.last).to have_attributes(
          name: 'user_updated',
          admin:,
          namespace: 'entreprise',
          entity: user
        )
      end

      it 'allows adding providers to a user' do
        add_provider_to_user

        expect(page).to have_css('.fr-alert.fr-alert--success')
        expect(user.reload.provider_uids).to contain_exactly('insee', 'dgfip')

        within("##{dom_id(user)}") do
          within('.user-providers') do
            expect(page).to have_text('INSEE')
            expect(page).to have_text('DGFIP')
          end
        end
      end

      it 'keeps the providers of the other API, which the form does not show' do
        user.update!(provider_uids: %w[insee cnous])

        add_provider_to_user

        expect(user.reload.provider_uids).to contain_exactly('insee', 'dgfip', 'cnous')
      end

      describe 'removing all providers from a user' do
        subject(:remove_all_providers) do
          visit admin_users_path

          click_on dom_id(user, :edit)

          uncheck 'user_provider_uid_insee'

          click_on 'submit'
        end

        let!(:user) { create(:user, provider_uids: ['insee']) }

        it 'allows removing all providers from a user' do
          remove_all_providers

          expect(page).to have_css('.fr-alert.fr-alert--success')
          expect(user.reload.provider_uids).to be_empty

          within("##{dom_id(user)}") do
            within('.user-providers') do
              expect(page).to have_no_text('INSEE')
            end
          end
        end
      end
    end
  end
end
