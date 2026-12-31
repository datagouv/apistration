require 'rails_helper'

RSpec.describe 'Provider pings page', :js, app: :api_entreprise do
  it_behaves_like 'a provider pings page', 'api_entreprise', APIEntreprise::PINGS_URL, "#{APIEntreprise::BASE_URL}/ping"
end
