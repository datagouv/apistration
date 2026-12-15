# frozen_string_literal: true

require 'rails_helper'

RSpec.describe APIEntreprise::AuthorizationRequestMailer do
  it_behaves_like 'an authorization request mailer'

  describe 'editor delegation request mails' do
    let(:authorization_request) { create(:authorization_request, :with_all_contacts, scopes: ['entreprises']) }

    before do
      create(:editor_delegation_request, authorization_request:, editor_delegation_campaign: create(:editor_delegation_campaign, editor: create(:editor, name: 'Omnikles ')))
    end

    {
      'delegation_editeur_demande_recue' => 'a bien été soumise',
      'demande_validee' => 'a été validée',
      'delegation_editeur_demande_refusee' => 'a été refusée'
    }.each do |method, status|
      describe "##{method}" do
        subject(:mail) { described_class.public_send(method, { to: 'demandeur@saint-exemple.fr', authorization_request: }) }

        it 'tells the demandeur what happens to the access through the editor' do
          body = mail.html_part.decoded

          expect(mail.to).to eq(['demandeur@saint-exemple.fr'])
          expect(mail.subject).to include(authorization_request.external_id)
          expect(body).to include(status)
          expect(body).to include('Omnikles')
        end

        it 'does not mention any token' do
          expect(mail.html_part.decoded).not_to match(/jeton|clé d'accès/i)
        end
      end
    end
  end
end
