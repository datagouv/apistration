class Admin::EditorDelegations::CaptureDelegationAttributes < ApplicationInteractor
  def call
    context.admin_after_attributes = {
      'editor_id' => context.delegation.editor_id,
      'editor_name' => context.delegation.editor.name
    }
  end
end
