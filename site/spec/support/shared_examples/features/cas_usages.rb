# frozen_string_literal: true

RSpec.shared_examples 'a cas usages feature' do |api_module, path_prefix = nil|
  let(:fiches_pratiques_class) { api_module::FichePratique }
  let(:index_path_method) { path_prefix ? "#{path_prefix}_cas_usages_path" : 'cas_usages_path' }
  let(:show_path_method) { path_prefix ? "#{path_prefix}_cas_usage_path" : 'cas_usage_path' }

  describe 'index' do
    it 'does not raise error' do
      expect {
        visit send(index_path_method)
      }.not_to raise_error
    end

    it 'uses fiches path' do
      visit send(index_path_method)

      expect(page).to have_current_path('/fiches', ignore_query: true)
    end

    it 'redirects legacy cas usages path' do
      visit '/cas_usages'

      expect(page).to have_current_path('/fiches', ignore_query: true)
    end
  end

  describe 'show' do
    it 'does not raise error' do
      fiches_pratiques_class.all.each do |fiche_pratique|
        visit send(show_path_method, uid: fiche_pratique.uid)
        expect(page).to have_current_path(send(show_path_method, fiche_pratique.uid), ignore_query: true)
        expect(send(show_path_method, fiche_pratique.uid)).to start_with('/fiches/')
      end
    end

    it 'sends every link to this site to a section or a page that exists' do
      dead_links = fiches_pratiques_class.all.flat_map do |fiche_pratique|
        visit send(show_path_method, uid: fiche_pratique.uid)
        sheet = Capybara.string(page.html)
        sheet_path = URI(current_url).path
        on_sheet, elsewhere = links_to_this_site.partition { |url| url.path == sheet_path }

        missing_sections = on_sheet.select { |url| url.fragment && !section_exists?(sheet, url.fragment) }
        missing_pages = elsewhere.uniq(&:request_uri).reject { |url| page_exists?(url) }
        (missing_sections + missing_pages).map { |url| "#{fiche_pratique.uid}: #{url}" }
      end

      expect(dead_links).to be_empty
    end

    it 'does not offer the sheet being read among the other sheets' do
      fiches_pratiques_class.all.each do |fiche_pratique|
        sheet_path = send(show_path_method, uid: fiche_pratique.uid)
        visit sheet_path

        expect(page).to have_no_css(".other-use-cases a[href='#{sheet_path}']")
      end
    end

    it 'redirects to root path when cas_usage is not found' do
      visit send(show_path_method, uid: '0123456789')
      expect(page).to have_current_path root_path
    end
  end

  def links_to_this_site
    sheet_url = URI(current_url)
    hrefs = all('#cas-usage a[href]', visible: :all).map { |link| link[:href] }.uniq
    hrefs.map { |href| URI.join(sheet_url, with_accents_escaped(href)) }.select { |url| url.host == sheet_url.host }
  end

  def with_accents_escaped(href)
    URI::RFC2396_PARSER.escape(href, /[^[:ascii:]]/)
  end

  def page_exists?(url)
    visit url.request_uri
    page.status_code == 200 && URI(current_url).path == url.path
  rescue ActionController::RoutingError
    false
  end

  def section_exists?(sheet, fragment)
    id = URI::RFC2396_PARSER.unescape(fragment)
    sheet.has_css?("[id='#{id}'], a[name='#{id}']", visible: :all, wait: 0)
  end
end
