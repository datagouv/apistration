EditorProfileTab = Data.define(:key, :label, :partial, :locals, :gaps) do
  def self.for_section(section, editor:, gaps:, admin:)
    new(key: section.key, label: section.label, partial: "shared/editor_profile/#{section.key}", locals: { editor:, section:, admin: }, gaps: gaps.for_section(section.key).size)
  end
end
