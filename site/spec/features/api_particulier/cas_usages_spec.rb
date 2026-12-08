# frozen_string_literal: true

require 'rails_helper'
require_relative '../../support/shared_examples/features/cas_usages'

RSpec.describe 'Cas usages pages', app: :api_particulier do
  it_behaves_like 'a cas usages feature', APIParticulier, 'api_particulier'

  it 'still opens a section from a link shared before, copied with its button or from the summary' do
    {
      'modalite_appel_france_connect' => {
        'une-modalité-dappel-majeure-aux-données-api-particulier' => '1-modalite-appel-majeure',
        'liste-des-api-franceconnectées' => 'liste-api-particulier-franceconnectees',
        'ce-que-cela-change-pour-vous-et-vos-usagers' => '2-ce-que-cela-change-pour-vous',
        'fonctionnement-des-api-franceconnectées' => '3-fonctionnement-api-franceconnectees',
        'synthèse--franceconnect-vs-les-autres-modalités' => '4-synthese',
        'étapes-daccès-et-dintégration' => '5-acces-implementation'
      },
      'modalite_formulaire_qf' => {
        'kit-de-communication-auprès-des-particuliers' => 'kit-communication',
        'guide-dutilisation-pour-les-collectivités' => 'guide-utilisation-collectivites',
        'guide-dintégration-pour-les-éditeurs' => 'guide-integration-editeur',
        'conditions-dutilisation-du-service' => 'cgu'
      }
    }.each do |uid, sections|
      visit api_particulier_cas_usage_path(uid:)

      sections.each do |copied_id, summary_id|
        expect(page).to have_css("[id='#{copied_id}'] [id='#{summary_id}']", visible: :all)
      end
    end
  end
end
