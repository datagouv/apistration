# frozen_string_literal: true

RSpec.shared_examples 'a documentation feature' do
  describe 'developers' do
    it 'does not raise error' do
      expect {
        visit developers_path
      }.not_to raise_error
    end

    it 'lets a keyboard or screen reader user copy the link to a section, and says it is copied', :js do
      visit developers_path
      page.execute_script("Object.defineProperty(navigator, 'clipboard', { value: { writeText: () => Promise.resolve() } })")

      find_button('Copier le lien vers la section « Respecter la volumétrie »').click

      expect(page).to have_css('[role="status"]', text: 'Lien copié !', visible: :all)
    end

    it 'says nothing is copied when the browser refuses the copy', :js do
      visit developers_path
      page.execute_script("Object.defineProperty(navigator, 'clipboard', { value: { writeText: () => Promise.reject(new Error('refused')) } })")

      find_button('Copier le lien vers la section « Respecter la volumétrie »').click

      expect(page).to have_no_css('[role="status"]', text: 'Lien copié !', visible: :all)
    end

    it 'names the copy-link button after the section title, without the emoji screen readers skip', :js do
      visit developers_path

      expect(page).to have_button('Copier le lien vers la section « Spécifications générales »', exact: true)
    end
  end
end
