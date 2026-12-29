require 'csv'

class Editor::AuthorizationRequestsController < EditorController
  include ExternalUrlHelper

  def index
    @q = build_search_query

    respond_to do |format|
      format.html do
        @authorization_requests = @q.result(distinct: true).page(params[:page])
        render :index
        reveal_copied_tokens if FeatureFlags.token_reveal?
      end
      format.csv { send_csv_data }
    end
  end

  private

  def reveal_copied_tokens
    Token::RevealEditorList.call(
      editor: current_editor,
      authorization_requests: @authorization_requests.reject(&:suspended?),
      impersonating: true_user != current_user
    )
  end

  def build_search_query
    current_editor
      .authorization_requests(api: namespace)
      .includes(:latest_active_token, :demandeur, :organization)
      .where(status: 'validated')
      .ransack(params[:q])
  end

  def send_csv_data
    send_data generate_csv(@q.result(distinct: true)),
      filename: csv_filename,
      type: 'text/csv'
  end

  def csv_filename
    "habilitations_#{Time.zone.today}.csv"
  end

  def generate_csv(authorization_requests)
    CSV.generate(headers: true, write_converters: CsvFormulaNeutralizer.write_converters) do |csv|
      csv << %w[datapass_id datapass_url intitule token_expiration siret demandeur_email]

      authorization_requests.where(status: 'validated').each do |authorization_request|
        csv << generate_line(authorization_request)
      end
    end
  end

  def generate_line(authorization_request)
    [
      authorization_request.external_id,
      datapass_public_authorization_request_url(authorization_request.public_id),
      authorization_request.intitule,
      authorization_request.latest_active_token&.exp.present? ? Time.zone.at(authorization_request.latest_active_token.exp).to_datetime : nil,
      authorization_request.siret,
      authorization_request.demandeur&.email
    ]
  end
end
