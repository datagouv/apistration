RSpec.describe MarkdownInterpolator do
  subject(:html) { described_class.new(content).perform }

  context 'with a Markdown table tagged as a DSFR table' do
    let(:content) { "{:.fr-table}\n| A | B |\n| - | - |\n| 1 | 2 |\n" }

    it 'renders the table inside the markup DSFR 1.15 styles' do
      expect(html).to include('<div class="fr-table fr-table--bordered fr-table--multiline">', 'fr-table__wrapper', 'fr-table__container', 'fr-table__content')
    end

    it 'keeps the DSFR class off the table element itself' do
      expect(html).to include('<table>')
    end
  end

  context 'with a DSFR Markdown table carrying another class' do
    let(:content) { "{:.fr-table .fr-table--large}\n| A | B |\n| - | - |\n| 1 | 2 |\n" }

    it 'keeps that class on the DSFR block' do
      expect(html).to include('<div class="fr-table fr-table--large fr-table--bordered fr-table--multiline">')
    end
  end

  context 'with a DSFR Markdown table given a caption' do
    let(:content) { "{:.fr-table caption=\"Plafonds & seuils\"}\n| A | B |\n| - | - |\n| 1 | 2 |\n" }

    it 'titles the table with that caption, for screen readers listing the tables' do
      expect(html).to match(%r{<table>\s*<caption>Plafonds &amp; seuils</caption>})
    end
  end

  context 'with a DSFR Markdown table' do
    let(:content) { "{:.fr-table}\n| API | Modalité |\n| - | :-: |\n| **AAH** | Identité pivot |\n" }

    it 'ties each column header to its column' do
      expect(html).to include('<th scope="col">API</th>', '<th scope="col" style="text-align: center">Modalité</th>')
    end

    it 'keeps the first cell of each row a data cell' do
      expect(html).to include('<td><strong>AAH</strong></td>')
    end
  end

  context 'with a DSFR Markdown table whose top-left cell is empty' do
    let(:content) { "{:.fr-table}\n|   | FranceConnect |\n| - | - |\n| **Action** | Connexion |\n" }

    it 'leaves the corner out of the headers, since it heads nothing' do
      expect(html).to match(%r{<thead>\s*<tr>\s*<td></td>\s*<th scope="col">FranceConnect</th>})
    end
  end

  context 'with a DSFR Markdown table given row headers' do
    let(:content) { "{:.fr-table row-headers=\"true\"}\n| Critère | FranceConnect |\n| :- | - |\n| **Action** | Connexion |\n| **Délai** | Immédiat |\n" }

    it 'heads each row with its first cell, so every value is read with its row' do
      expect(html).to include(
        '<th scope="row" style="text-align: left"><strong>Action</strong></th>',
        '<th scope="row" style="text-align: left"><strong>Délai</strong></th>',
        '<td>Connexion</td>'
      )
    end

    it 'keeps the option out of the page' do
      expect(html).not_to include('row-headers')
    end
  end

  context 'with an untagged Markdown table' do
    let(:content) { "| A | B |\n| - | - |\n| 1 | 2 |\n" }

    it 'leaves the table as it is' do
      expect(html).to include('<table>')
      expect(html).not_to include('fr-table')
    end
  end

  context 'with a Markdown link opening in a new tab' do
    let(:content) { '[Légifrance](https://www.legifrance.gouv.fr){:target="_blank"}' }

    it 'prevents the opened page from reaching window.opener' do
      expect(html).to include('rel="noopener noreferrer"')
    end

    it 'tells screen reader users that the link opens a new window' do
      expect(html).to include('Légifrance<span class="fr-sr-only">(nouvelle fenêtre)</span></a>')
    end
  end

  context 'with an HTML link opening in a new tab' do
    let(:content) { '<a href="https://www.legifrance.gouv.fr" target="_blank">Légifrance</a>' }

    it 'prevents the opened page from reaching window.opener' do
      expect(html).to include('rel="noopener noreferrer"')
    end

    it 'tells screen reader users that the link opens a new window' do
      expect(html).to include('Légifrance<span class="fr-sr-only">(nouvelle fenêtre)</span></a>')
    end
  end

  context 'with a link opening in the same tab' do
    let(:content) { '[Légifrance](https://www.legifrance.gouv.fr)' }

    it 'leaves the link untouched' do
      expect(html).not_to include('rel=')
      expect(html).not_to include('nouvelle fenêtre')
    end
  end
end
