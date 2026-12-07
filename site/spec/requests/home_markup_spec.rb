require 'rails_helper'

RSpec.describe 'Home page markup read by screen readers' do
  def page
    Capybara.string(response.body)
  end

  %w[entreprise particulier].each do |api|
    context "with API #{api.capitalize}" do
      before do
        stub_simplifions
        Simplifions::RefreshCasUsagesJob.perform_now
        host! "#{api}.api.localtest.me"
        get '/'
      end

      it 'hides every decorative emoji from screen readers' do
        spoken_emojis = Nokogiri::HTML(response.body).xpath('//body//text()').select do |text|
          text.text.match?(/\p{Extended_Pictographic}/) &&
            text.ancestors.none? { |node| node.is_a?(Nokogiri::XML::Element) && node['aria-hidden'] == 'true' }
        end

        expect(spoken_emojis.map { |text| text.text.strip }).to be_empty
      end

      it 'keeps the main title free of block elements' do
        expect(page).to have_css('h1')
        expect(page).to have_no_css('h1 div')
      end

      it 'gives the footer logo link a title that repeats its visible label' do
        expect(page).to have_css('.fr-footer__brand a[title="Retour à l’accueil du site - République Française"]')
      end

      it 'marks English words so screen readers pronounce them in English' do
        expect(page).to have_css('.fr-footer__bottom-link span[lang="en"]', text: 'changelog')
        expect(page).to have_css('span[lang="en"]', text: 'back-office')
      end
    end
  end
end
