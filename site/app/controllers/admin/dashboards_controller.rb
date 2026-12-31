class Admin::DashboardsController < AdminController
  TELEX_LENGTH = 10

  def show
    @telex_entries = TelexEntry.visible_from(namespace).recent.limit(TELEX_LENGTH)
  end
end
