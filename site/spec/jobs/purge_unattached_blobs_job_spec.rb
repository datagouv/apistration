require 'rails_helper'

RSpec.describe PurgeUnattachedBlobsJob do
  def blob(created_at:)
    ActiveStorage::Blob.create_and_upload!(io: StringIO.new('siret;contact_email'), filename: 'etablissements.csv').tap { |blob| blob.update!(created_at:) }
  end

  it 'purges the import files left by previews older than a day, keeping recent ones and attached documents' do
    abandoned = blob(created_at: 2.days.ago)
    recent = blob(created_at: 1.hour.ago)
    request = create(:editor_delegation_request)
    request.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4'), filename: '21750001600019.pdf')
    request.cadre_juridique_documents.blobs.sole.update!(created_at: 2.days.ago)

    described_class.perform_now

    expect(ActiveStorage::Blob.exists?(abandoned.id)).to be(false)
    expect(ActiveStorage::Blob.exists?(recent.id)).to be(true)
    expect(request.reload.cadre_juridique_documents).to be_attached
  end
end
