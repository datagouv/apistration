class VersionMigration::Group
  attr_reader :editor, :callers

  delegate :editor_contacts, :habilitation_contacts, :reach?, to: :recipients

  def initialize(editor, callers)
    @editor = editor
    @callers = callers.sort_by { |caller| -caller.old_total }
  end

  def id
    editor&.id || 'sans-editeur'
  end

  def name
    editor&.name || 'Sans éditeur'
  end

  def old_total
    callers.sum(&:old_total)
  end

  def unreachable_editor?
    editor.present? && editor_contacts.empty?
  end

  def people
    recipients.all
  end

  private

  def recipients
    @recipients ||= VersionMigration::Recipients.new(editor, callers)
  end
end
