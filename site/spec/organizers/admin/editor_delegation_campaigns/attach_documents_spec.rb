RSpec.describe Admin::EditorDelegationCampaigns::AttachDocuments, type: :organizer do
  subject(:result) { described_class.call(editor_delegation_campaign: campaign, files:, admin:, namespace: 'particulier') }

  let(:admin) { create(:user, :admin) }
  let(:campaign) { create(:editor_delegation_campaign, :imported, cadre_juridique_document_required: true) }
  let!(:request) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019') }
  let(:pdf) { "%PDF-1.4\n" }

  before { stub_datapass_referential }

  def upload(name, content = pdf)
    file = Tempfile.new(['upload', File.extname(name)])
    file.binmode
    file.write(content)
    file.rewind
    Rack::Test::UploadedFile.new(file.path, 'application/octet-stream', true, original_filename: name)
  end

  def outcomes
    result.outcomes.to_h { |outcome| [outcome.name, outcome.status] }
  end

  context 'with PDF named after the SIRET' do
    let(:files) { [upload('21750001600019-2.pdf'), upload('21750001600019.PDF')] }

    it 'attaches siret.pdf and siret-2.pdf to the same establishment' do
      expect(outcomes).to eq('21750001600019.PDF' => 'attached', '21750001600019-2.pdf' => 'attached')
      expect(request.reload.cadre_juridique_documents.map { |document| document.filename.to_s }).to contain_exactly('21750001600019.PDF', '21750001600019-2.pdf')
      expect(request.missing_for_signature).not_to include('cadre_juridique_document')
    end

    it 'records an admin activity with the report' do
      result

      expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_documents_attached', entity: campaign, after_attributes: { 'attached' => %w[21750001600019.PDF 21750001600019-2.pdf] })
    end
  end

  context 'with files that cannot be attached' do
    let(:files) do
      [
        upload('convention creche.pdf'),
        upload('21750001600019-3.pdf', 'not a pdf'),
        upload('13002526500013.pdf'),
        upload('21750001600019-4.pdf', pdf + ('0' * EditorDelegationRequest::MAX_DOCUMENT_SIZE))
      ]
    end

    it 'reports an unrecognized name or content, a SIRET outside the campaign and a file over 10 MB, attaching none' do
      expect(outcomes).to eq(
        'convention creche.pdf' => 'unrecognized',
        '21750001600019-3.pdf' => 'unrecognized',
        '13002526500013.pdf' => 'unknown_siret',
        '21750001600019-4.pdf' => 'too_large'
      )
      expect(request.reload.cadre_juridique_documents).to be_empty
    end
  end

  context 'with a seventh file for a SIRET, over several deposits' do
    let(:files) { [upload('21750001600019-6.pdf'), upload('21750001600019-7.pdf'), upload('21750001600019.pdf', "%PDF-new\n")] }

    before do
      (1..5).each do |rank|
        name = rank == 1 ? '21750001600019.pdf' : "21750001600019-#{rank}.pdf"
        request.cadre_juridique_documents.attach(io: StringIO.new(pdf), filename: name, content_type: 'application/pdf')
      end
    end

    it 'replaces a file deposited again under the same name and refuses files beyond 6' do
      expect(outcomes).to eq('21750001600019.pdf' => 'attached', '21750001600019-6.pdf' => 'attached', '21750001600019-7.pdf' => 'over_limit')
      expect(request.reload.cadre_juridique_documents.size).to eq(6)
      expect(request.cadre_juridique_documents.find { |document| document.filename.to_s == '21750001600019.pdf' }.download).to eq("%PDF-new\n")
    end
  end

  context 'with a zip archive' do
    let(:files) do
      buffer = Zip::OutputStream.write_buffer do |zip|
        zip.put_next_entry('conventions/21750001600019.pdf')
        zip.write(pdf)
        zip.put_next_entry('__MACOSX/conventions/._21750001600019.pdf')
        zip.write('metadata')
      end
      [upload('conventions.zip', buffer.string)]
    end

    it 'attaches the PDF it holds, ignoring macOS metadata' do
      expect(outcomes).to eq('21750001600019.pdf' => 'attached')
    end
  end

  context 'with a zip archive holding an accented file name' do
    let(:files) do
      buffer = Zip::OutputStream.write_buffer do |zip|
        zip.put_next_entry('21750001600019.pdf')
        zip.write(pdf)
        zip.put_next_entry('crèche.pdf')
        zip.write(pdf)
      end
      [upload('conventions.zip', buffer.string)]
    end

    it 'reports the accented name as unrecognized and records the activity' do
      expect(outcomes).to eq('21750001600019.pdf' => 'attached', 'crèche.pdf' => 'unrecognized')
      expect(AdminActivity.last.after_attributes).to include('unrecognized' => ['crèche.pdf'])
    end
  end

  context 'with an empty zip file' do
    let(:files) { [upload('conventions.zip', '')] }

    it 'fails with a readable message' do
      expect(result).to be_failure
      expect(result.message).to include('zip')
    end
  end
end
