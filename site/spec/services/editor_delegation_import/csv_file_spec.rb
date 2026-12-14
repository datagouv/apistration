require 'rails_helper'

RSpec.describe EditorDelegationImport::CsvFile do
  it 'reads a comma separated UTF-8 file, headers trimmed and downcased' do
    rows = described_class.parse("SIRET , contact_email\n13002526500013, a@creche.fr \n")

    expect(rows).to eq([{ 'siret' => '13002526500013', 'contact_email' => 'a@creche.fr' }])
  end

  it 'reads a semicolon separated Excel export, with its byte order mark or in Windows-1252' do
    utf8 = "#{described_class::BOM}siret;contact_metier_family_name\n13002526500013;Hélène\n"

    expect(described_class.parse(utf8).sole['contact_metier_family_name']).to eq('Hélène')
    expect(described_class.parse(utf8.delete_prefix(described_class::BOM).encode('Windows-1252')).sole['contact_metier_family_name']).to eq('Hélène')
  end

  it 'keeps blank cells as nil' do
    expect(described_class.parse("siret,contact_email\n13002526500013,\n").sole['contact_email']).to be_nil
  end

  it 'refuses a file with a column twice, whose second values would be dropped' do
    expect { described_class.parse("siret;SIRET;contact_email\n21750001600019;13002526500013;a@creche.fr\n") }
      .to raise_error(described_class::Invalid, /siret/)
  end

  it 'refuses a file in an unknown encoding instead of failing' do
    expect { described_class.parse("siret;contact_metier_family_name\n13002526500013;\x81\n".b) }
      .to raise_error(described_class::Invalid)
  end
end
