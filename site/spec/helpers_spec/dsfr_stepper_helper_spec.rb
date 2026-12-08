require 'rails_helper'

RSpec.describe DsfrStepperHelper, type: :helper do
  describe '#dsfr_stepper' do
    it 'says in its title where the current step stands, not only through the drawn bars' do
      stepper = Capybara.string(helper.dsfr_stepper(current_step: 'Contacts', steps: %w[Responsable Projet Contacts Bilan]))

      expect(stepper).to have_css('h2.fr-stepper__title', text: 'Contacts')
      expect(stepper).to have_css('h2.fr-stepper__title .fr-stepper__state', text: 'Étape 3 sur 4')
    end
  end
end
