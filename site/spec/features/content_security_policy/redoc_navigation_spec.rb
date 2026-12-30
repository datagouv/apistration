require 'rails_helper'

RSpec.describe 'Leaving the OpenAPI page under the content security policy', :js, app: :api_entreprise do
  it 'loads the next page as a new document, which drops the worker exception granted to Redoc' do
    visit '/developpeurs/openapi'
    page.execute_script('window.stillOnRedocDocument = true')

    click_link 'Consulter les fiches du catalogue des API'

    expect(page).to have_current_path(endpoints_path)
    expect(page.evaluate_script('window.stillOnRedocDocument')).to be_nil
  end
end
