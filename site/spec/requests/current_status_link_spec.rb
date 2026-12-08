require 'rails_helper'

RSpec.describe 'Current status link' do
  def status_link
    Capybara.string(response.body).find('#current_status a')
  end

  def stub_hyperping(api, raw_status)
    stub_request(:get, "https://api-#{api}.hyperping.app/api/config?hostname=api-#{api}.hyperping.app")
      .to_return(status: 200, body: { globals: { topLevelStatus: { status: raw_status } } }.to_json)
  end

  {
    'API Entreprise' => ['entreprise', '/apis/status'],
    'API Particulier' => ['particulier', '/status/apis']
  }.each do |site, (api, path)|
    context "with #{site}" do
      before { host! "#{api}.api.localtest.me" }

      {
        'up' => 'tous les services fonctionnent',
        'outage' => 'incident en cours',
        'maintenance' => 'maintenance'
      }.each do |raw_status, state_in_words|
        it "says in words, not by the colour of the dot only, that the state is « #{state_in_words} »" do
          stub_hyperping(api, raw_status)

          get path

          expect(status_link).to have_text("Statuts des API : #{state_in_words}", exact: false, normalize_ws: true)
        end
      end

      it 'says the state is unknown when the status page does not answer' do
        stub_request(:get, /hyperping\.app/).to_timeout

        get path

        expect(status_link).to have_text('Statuts des API : état inconnu', normalize_ws: true)
      end

      it 'shows the unknown state before the frame loads its own content' do
        get '/'

        expect(status_link).to have_text('Statuts des API : état inconnu', normalize_ws: true)
        expect(status_link).to have_css('.circle[aria-hidden="true"]', visible: :all)
      end
    end
  end
end
