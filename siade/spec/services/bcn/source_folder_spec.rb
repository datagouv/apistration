RSpec.describe BCN::SourceFolder do
  subject(:download) { described_class.new('folder-id').download('v_mef_stat_11.csv') }

  let(:api) { 'https://fichiers.numerique.gouv.fr/api/v1.0' }

  before do
    stub_request(:get, "#{api}/items/folder-id/children/?page_size=200")
      .to_return(body: { next: "#{api}/items/folder-id/children/?page=2&page_size=200", results: [{ id: 'other', title: 'n_cursus.csv' }] }.to_json)
    stub_request(:get, "#{api}/items/folder-id/children/?page=2&page_size=200")
      .to_return(body: { next: nil, results: [{ id: 'file-id', title: 'v_mef_stat_11.csv' }] }.to_json)
    stub_request(:get, "#{api}/items/file-id/download/")
      .to_return(status: 302, headers: { 'Location' => 'https://fichiers.numerique.gouv.fr/media/item/file-id/v_mef_stat_11.csv' })
    stub_request(:get, 'https://fichiers.numerique.gouv.fr/media/item/file-id/v_mef_stat_11.csv')
      .to_return(body: "mef_stat_11;libelle_long\n")
  end

  it 'finds the file across the pages of the folder and downloads it through the API' do
    expect(download).to eq("mef_stat_11;libelle_long\n")
  end

  it 'fails when the folder has no such file' do
    expect { described_class.new('folder-id').download('missing.csv') }.to raise_error(described_class::FileNotFound)
  end
end
