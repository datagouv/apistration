class Admin::TelexEntriesController < AdminController
  def index
    @q = TelexEntry.visible_from(namespace).ransack(params[:q])
    @telex_entries = @q.result.recent.page(params[:page])
  end
end
