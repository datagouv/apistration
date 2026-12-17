class Admin::EditorDelegationImportsController < AdminController
  include EditorDelegationCampaignStorage

  MAX_FILE_SIZE = 5.megabytes

  before_action :set_campaign

  def preview
    file = params.expect(:file)
    return redirect_with_error('Fichier trop volumineux') if file.size > MAX_FILE_SIZE

    @analysis = EditorDelegationImport::Analysis.new(@campaign, EditorDelegationImport::CsvFile.parse(file.read))
    @signed_file_id = store(file) unless @analysis.error
  rescue EditorDelegationImport::CsvFile::Invalid => e
    redirect_with_error(t('editor_delegation_import.errors.unreadable', message: e.message))
  end

  def create
    blob = ActiveStorage::Blob.find_signed(params.expect(:signed_file_id))
    blob ? import(blob) : redirect_with_error(t('editor_delegation_import.errors.expired_preview'))
  end

  private

  def import(blob)
    result = Admin::EditorDelegationCampaigns::Import.call(editor_delegation_campaign: @campaign, rows: stored_rows(blob), admin: true_user, namespace:)
    blob.purge_later

    result.success? ? success_message(title: import_report(result)) : error_message(title: result.message)
    redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
  end

  def store(file)
    StorageUnavailable.guard { ActiveStorage::Blob.create_and_upload!(io: file.tap(&:rewind), filename: file.original_filename, content_type: 'text/csv') }
      .signed_id(expires_in: PurgeUnattachedBlobsJob::RETENTION)
  end

  def stored_rows(blob)
    EditorDelegationImport::CsvFile.parse(StorageUnavailable.guard { blob.download })
  end

  def set_campaign
    @editor = Editor.find(params.expect(:editor_id))
    @campaign = @editor.delegation_campaigns.find(params.expect(:delegation_campaign_id))
  end

  def redirect_with_error(message)
    error_message(title: message)
    redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
  end

  def import_report(result)
    counts = result.analysis.counts
    report = "Import terminé : #{result.created.size} créées, #{counts['update']} mises à jour, #{counts['existing_authorization']} habilitations existantes, #{counts['rejected'] + counts['duplicate']} lignes écartées"
    result.failures.any? ? "#{report}, #{result.failures.size} en échec (#{result.failures.map(&:first).join(', ')})" : report
  end
end
