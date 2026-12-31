require 'rails_helper'

RSpec.describe 'Provider pings page', :js, app: :api_particulier do
  it_behaves_like 'a provider pings page', 'api_particulier', APIParticulier::PINGS_URL, "#{APIParticulier::BASE_URL}/api"
end
