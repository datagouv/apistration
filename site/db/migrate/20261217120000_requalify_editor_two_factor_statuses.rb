class RequalifyEditorTwoFactorStatuses < ActiveRecord::Migration[8.1]
  def up = safety_assured { EditorProfileBackfillService.new(executor: self).requalify_two_factor_statuses }

  def down; end
end
