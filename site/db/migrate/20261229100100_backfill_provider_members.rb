class BackfillProviderMembers < ActiveRecord::Migration[8.1]
  def up = safety_assured { ProviderMemberBackfillService.new(executor: self).perform }

  def down; end
end
