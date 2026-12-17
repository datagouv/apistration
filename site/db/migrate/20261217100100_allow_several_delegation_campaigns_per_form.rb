class AllowSeveralDelegationCampaignsPerForm < ActiveRecord::Migration[8.1]
  def change
    remove_index :editor_delegation_campaigns, %i[editor_id datapass_form_uid], unique: true, name: 'idx_on_editor_id_datapass_form_uid_52da00b36b'
  end
end
