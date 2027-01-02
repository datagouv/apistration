class UserRequest::AllowedIpsChange::EditorTarget
  delegate :lock!, to: :@editor

  def initialize(editor)
    @editor = editor
  end

  def current_ips = @editor.allowed_ips

  def tolerated_ips = []

  def editors_filtering_instead = []

  def country_checked? = current_ips.empty?

  def changeable_by?(user, api:)
    user.editor_id == @editor.id && @editor.serves_api?(api)
  end

  def update(allowed_ips, admin:, namespace:)
    result = Admin::Editors::Update.call(editor: @editor, editor_params: { allowed_ips: }, admin:, namespace:)

    result.success? ? [] : @editor.errors.full_messages
  end
end
