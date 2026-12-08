require 'rails_helper'

RSpec.describe 'token renew page', app: :api_entreprise do
  let(:user) { token.users.first }
  let(:token) { create(:token) }

  before do
    login_as(user)

    visit token_renew_path(token)
  end

  it 'displays tokens datapass renew link' do
    expect(page).to have_link(href: datapass_reopen_authorization_request_url(token.authorization_request))
  end

  it 'says which links open a new window' do
    expect(page).to announce_every_new_window
  end

  it 'titles the page after the modal it shows' do
    expect(page).to have_title("Demander l'accès à d'autres API — API Entreprise", exact: true)
  end

  context 'with another user' do
    let(:user) { create(:user) }

    it 'redirects to account main page' do
      expect(page).to have_current_path(authorization_requests_path, ignore_query: true)
    end
  end
end
