require 'rails_helper'

RSpec.describe ApplicationHelper, type: :helper do
  describe '#auto_link' do
    it 'yields each detected URL to the given block' do
      result = helper.auto_link('See https://example.com for details') { |url| "#{url}(new tab)" }

      expect(result).to include('https://example.com(new tab)')
    end
  end

  describe '#full_page_title' do
    def rendered_title(namespace, title)
      allow(helper).to receive(:controller_path).and_return("#{namespace}/endpoints")
      helper.content_for(:page_title, title)
      ERB::Util.html_escape(helper.full_page_title)
    end

    it 'escapes an ampersand in the title once' do
      expect(rendered_title('api_particulier', 'Quotient familial CAF & MSA')).to eq('Quotient familial CAF &amp; MSA — API Particulier')
    end

    it 'escapes an apostrophe in the title once' do
      expect(rendered_title('api_entreprise', "Attestation d'immatriculation RNE")).to eq('Attestation d&#39;immatriculation RNE — API Entreprise')
    end
  end
end
