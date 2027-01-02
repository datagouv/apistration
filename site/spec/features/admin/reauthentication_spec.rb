RSpec.describe 'Admin: identity confirmation', :js, app: :api_entreprise do
  include ActiveSupport::Testing::TimeHelpers

  after { travel_back }

  let(:admin) { create(:user, :admin) }

  before { login_as(admin) }

  it 'tells the admin that a form submitted too late was not saved' do
    visit new_admin_editor_path
    travel 61.minutes

    fill_in 'editor_name', with: 'Éditeur trop tard'
    fill_in 'editor_siret', with: '12345678901234'
    click_on "Créer l'éditeur"

    expect(page).to have_text('Confirmez votre identité')
    expect(page).to have_text("Votre dernière action n'a pas été enregistrée")
    expect(Editor.where(name: 'Éditeur trop tard')).to be_empty
  end

  it 'leaves the page for the confirmation when a window is opened too late' do
    user = create(:user)
    token = create(:token, authorization_request: create(:authorization_request, :with_demandeur, demandeur: user, api: 'entreprise'))
    visit admin_user_tokens_path(user)
    expect(page).to have_link('Bannir')
    travel 61.minutes

    click_on 'Bannir'

    expect(page).to have_css('h1', text: 'Confirmez votre identité')
    expect(page).to have_current_path(admin_reauthentication_path(return_to: admin_user_tokens_path(user)))
    expect(token.reload).not_to be_blacklisted
  end
end
