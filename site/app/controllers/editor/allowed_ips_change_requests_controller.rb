class Editor::AllowedIpsChangeRequestsController < EditorController
  include AllowedIpsChangeRequestsManagement

  private

  def request_target = current_editor

  def request_api = namespace

  def return_path = editor_settings_path(onglet: 'security')

  def form_template = 'editor/allowed_ips_change_requests/new'
end
