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

  def show
    render partial: 'admin/editor_delegation_campaigns/import_status', locals: { campaign: @campaign }
  end

  def create
    blob = ActiveStorage::Blob.find_signed(params.expect(:signed_file_id))
    return redirect_with_error(t('editor_delegation_import.errors.expired_preview')) unless blob
    return redirect_with_error('Un import est déjà en cours pour cette campagne') unless start_import(blob)

    success_message(title: 'Import lancé', description: 'Le rapport s’affiche sur cette page à la fin de l’import.')
    redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
  end

  private

  def start_import(blob)
    EditorDelegationCampaign.transaction do
      next false unless @campaign.start_import!

      EditorDelegationImportJob.perform_later(@campaign.id, blob.id, true_user.id, namespace, @campaign.import_token) || raise(ActiveRecord::Rollback)
    end
  end

  def store(file)
    StorageUnavailable.guard { ActiveStorage::Blob.create_and_upload!(io: file.tap(&:rewind), filename: file.original_filename, content_type: 'text/csv') }
      .signed_id(expires_in: PurgeUnattachedBlobsJob::RETENTION)
  end

  def set_campaign
    @editor = Editor.find(params.expect(:editor_id))
    @campaign = @editor.delegation_campaigns.find(params.expect(:delegation_campaign_id))
  end

  def redirect_with_error(message)
    error_message(title: message)
    redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
  end
end
