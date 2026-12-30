class APIEntreprise::PagesController < APIEntrepriseController
  layout :page_layout

  content_security_policy only: %i[redoc redoc_editor] do |policy|
    policy.worker_src :self, :blob
  end

  def current_status
    @current_status = StatusPage.new(namespace).current_status

    respond_to do |format|
      format.html { render 'shared/pages/current_status', layout: false }
    end
  end

  def home
    @endpoints_sample = APIEntreprise::Endpoint.all.sample(3)
    @providers = APIEntreprise::Provider.all
    @socle_de_base = APIEntreprise::FichePratique.find('socle_de_base')
    @cas_usages_sample = APIEntreprise::CasUsage.all.sample(2)
  end

  def newsletter; end

  def cgu; end

  def donnees_personnelles; end

  def mentions
    render 'shared/pages/mentions'
  end

  def accessibility
    render 'shared/pages/accessibility'
  end

  def sitemap
    render 'shared/pages/sitemap'
  end

  def redoc
    render 'shared/pages/redoc'
  end

  def redoc_editor
    render 'shared/pages/redoc', locals: { title: t('shared.pages.redoc.editor.title'), intro: t('shared.pages.redoc.editor.intro_html'), catalogue: false }
  end

  private

  def page_layout
    case action_name
    when 'home', 'newsletter'
      'api_entreprise/no_container'
    end
  end
end
