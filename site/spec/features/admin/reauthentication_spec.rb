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
end
