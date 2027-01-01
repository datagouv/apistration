class SecurityReview::UnlinkedEditor < SecurityReview::Problem
  MIN_SHARE_OF_CALLS = 0.5

  def raised?
    editor_by_demarche.present? || shares_by_editor.any?
  end

  def facts
    [editor_by_demarche, *shares_by_editor.keys].compact.map(&:id).uniq.sort
  end

  def editor_by_demarche
    editor = subject.editor_directory.for_demarche(authorization_request.demarche)

    editor unless subject.delegated_editors.include?(editor)
  end

  def shares_by_editor
    @shares_by_editor ||= (calls_by_editor.keys - subject.delegated_editors)
      .index_with { |editor| subject.share_of(calls_by_editor[editor]) }
      .select { |_editor, share| share >= MIN_SHARE_OF_CALLS }
  end

  private

  def calls_by_editor
    @calls_by_editor ||= subject.calls.each_with_object({}) do |call, index|
      subject.editor_directory.for_ip(call.ip).each { |editor| (index[editor] ||= []) << call }
    end
  end
end
