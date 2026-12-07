# frozen_string_literal: true

RSpec.shared_examples 'an endpoints show feature' do |api_module, default_uid, example_content|
  let(:endpoint) { api_module::Endpoint.find(uid) }
  let(:uid) { default_uid }
  let(:api_status) { 200 }
  let(:ping_status) { 'ok' }

  before do
    stub_request(:get, endpoint.ping_url).to_return(status: api_status, body: { status: ping_status }.to_json) if endpoint.ping_url

    visit endpoint_path(uid:)
  end

  it 'displays basic information' do
    expect(page).to have_text(endpoint.title)
  end

  it 'displays link to test cases' do
    expect(page).to have_link(I18n.t("#{api_module.name.underscore}.endpoints.details.test_cases").to_s, href: endpoint.test_cases_external_url)
  end

  describe 'real time status', :js do
    context 'when endpoint is up' do
      let(:api_status) { 200 }

      it 'displays UP status in the mobile and desktop copies' do
        expect(page).to have_css('.api-status-ok', count: 2, visible: :all)
      end
    end

    context 'when the provider is under maintenance' do
      let(:ping_status) { 'maintenance' }

      it 'displays MAINTENANCE status, as the provider pings page does' do
        expect(page).to have_css('.api-status-maintenance')
      end
    end

    context 'when endpoint is down' do
      let(:api_status) { 502 }

      it 'displays DOWN status' do
        expect(page).to have_css('.api-status-ko')
      end
    end
  end

  describe 'each endpoint' do
    api_module::Endpoint.all.each do |single_endpoint|
      it "works for #{single_endpoint.uid} endpoint" do
        visit endpoint_path(uid: single_endpoint.uid)

        expect(page).to have_css("##{dom_id(single_endpoint)}")

        sommaire_targets = page.all('nav[aria-label="Sommaire de la page"] a', visible: :all).pluck(:href)
        expect(sommaire_targets).not_to be_empty
        sommaire_targets.each { |target| expect(page).to have_css(target, visible: :all) }

        frame_ids = page.all('turbo-frame[id]', visible: :all).pluck(:id)
        expect(frame_ids).to eq(frame_ids.uniq)
      end
    end
  end

  describe 'actions' do
    describe 'click on example', :js do
      it 'opens modal with example' do
        click_link 'example_link'

        within('#main-modal-content') do
          expect(page).to have_text(example_content)
        end
      end

      it 'names the modal after the title of the example' do
        click_link 'example_link'

        title = find('#main-modal-content :is(h1, h2, h3)[id]', text: 'Exemple de réponse (JSON)')
        expect(page).to have_css("#main-modal[aria-labelledby='#{title[:id]}']")
      end
    end
  end
end
