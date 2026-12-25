RSpec.describe 'Quick login links on the login page', app: :api_entreprise do
  before do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new(environment))

    visit login_path
  end

  context 'when in staging' do
    let(:environment) { 'staging' }

    it 'offers to sign in with a predefined account, besides ProConnect' do
      expect(page).to have_button('login_pro_connect')
      expect(page).to have_link('user@yopmail.com', href: dev_login_path(email: 'user@yopmail.com'))
    end
  end

  context 'when in sandbox' do
    let(:environment) { 'sandbox' }

    it 'only offers ProConnect' do
      expect(page).to have_button('login_pro_connect')
      expect(page).to have_no_text('Connexion rapide')
      expect(page).to have_no_css('a[href*="dev-login"]')
    end
  end
end
