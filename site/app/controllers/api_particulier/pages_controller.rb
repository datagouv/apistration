class APIParticulier::PagesController < APIParticulierController
  layout :page_layout

  content_security_policy only: %i[redoc redoc_editor redoc_v2 redoc_v3] do |policy|
    policy.worker_src :self, :blob
  end

  def current_status
    @current_status = StatusPage.new(namespace).current_status

    respond_to do |format|
      format.html { render 'shared/pages/current_status', layout: false }
    end
  end

  def home
    @providers = APIParticulier::Provider.all
    @endpoints_sample = APIParticulier::Endpoint.all.sample(3)
    @cas_usages_sample = APIParticulier::CasUsage.all.sample(3)
  end

  def cgu
    render content_type: 'application/pdf',
      body: Rails.public_path.join('files/cgu-api-particulier-2022-03.pdf').read,
      filename: 'cgu-api-particulier-2022-03.pdf'
  end

  def donnees_personnelles; end

  def redoc
    render 'shared/pages/redoc'
  end

  def redoc_editor
    render 'shared/pages/redoc', locals: { title: t('shared.pages.redoc.editor.title'), intro: t('shared.pages.redoc.editor.intro_html'), catalogue: false }
  end

  def redoc_v2
    render 'shared/pages/redoc'
  end

  def redoc_v3
    render 'shared/pages/redoc'
  end

  def mentions
    render 'shared/pages/mentions'
  end

  def newsletter; end

  def accessibility
    render 'shared/pages/accessibility'
  end

  def sitemap
    render 'shared/pages/sitemap'
  end

  private

  def page_layout
    case action_name
    when 'home', 'newsletter'
      'api_particulier/no_container'
    end
  end
end
