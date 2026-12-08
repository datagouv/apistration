RSpec::Matchers.define :announce_every_new_window do
  def unannounced_new_window_links(page)
    page.all('a[target="_blank"]', visible: :all).reject do |link|
      link.has_css?('.fr-sr-only', text: 'nouvelle fenêtre', visible: :all)
    end
  end

  match { |page| unannounced_new_window_links(page).none? }

  failure_message do |page|
    hrefs = unannounced_new_window_links(page).pluck(:href)

    "expected each new window link to say « (nouvelle fenêtre) » to screen readers, found without: #{hrefs.join(', ')}"
  end
end
