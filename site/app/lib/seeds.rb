class Seeds
  KEPT_TABLES = /\Agood_job/

  def perform
    @user = create_main_user
    @contact = create_contact
    @contact_metier = create_contact_metier

    create_editor
    create_provider_user
    create_api_entreprise_admin
    create_api_particulier_admin
    create_data_for_api_entreprise
    create_data_for_api_particulier
    create_data_shared
    create_editor_delegations
    create_editor_token
    create_audit_notifications
    create_provider_dashboard_data
    create_admin_activities
  end

  def flushdb
    raise 'Not in production!' if Rails.env.production?

    connection = ActiveRecord::Base.connection
    connection.truncate_tables(*seeded_tables(connection))
  end

  def seeded_tables(connection)
    (connection.tables - [ActiveRecord::Base.schema_migrations_table_name, ActiveRecord::Base.internal_metadata_table_name])
      .grep_v(KEPT_TABLES)
  end

  def create_scopes(api)
    namespace = "api_#{api}/"
    RouteScopesStore.instance.index
      .select { |controller, _| controller.start_with?(namespace) }
      .values.flatten.uniq
  end

  private

  def create_data_for_api_entreprise
    @scopes_entreprise = create_scopes('entreprise')

    create_api_entreprise_token_valid
    create_api_entreprise_recette_token

    create_api_entreprise_token_blacklisted
    create_api_entreprise_token_expired
    create_api_entreprise_authorization_refused
    create_api_entreprise_contact_technique_only
  end

  def create_data_for_api_particulier
    @scopes_particulier = create_scopes('particulier')

    create_api_particulier_token_valid
  end

  def create_data_shared
    create_magic_link
  end

  def create_main_user
    create_user(
      email: 'user@yopmail.com',
      first_name: 'Jean',
      last_name: 'Dupont'
    )
  end

  def create_contact
    create_user(
      email: 'contact_technique@yopmail.com',
      first_name: 'Justine',
      last_name: 'Martin'
    )
  end

  def create_contact_metier
    create_user(
      email: 'contact_metier@yopmail.com',
      first_name: 'Camille',
      last_name: 'Bernard'
    )
  end

  def create_editor
    @editor = Editor.create!(
      name: 'MGDIS',
      apis: %w[entreprise],
      copy_token: true,
      editor_tokens_ready: true,
      siret: '32816124500027',
      role: 'manages_token',
      deployment_type: 'saas',
      domain: 'mgdis.fr',
      languages: 'Java',
      description: 'Éditeur de solutions de gestion financière pour le secteur public'
    )
    create_user(
      email: 'editeur@yopmail.com',
      first_name: 'Edouard',
      last_name: 'Lefevre',
      editor: @editor
    )
    create_user(
      email: 'dev-mgdis@yopmail.com',
      first_name: 'Sophie',
      last_name: 'Durand',
      editor: @editor
    )

    atexo = Editor.create!(
      name: 'Atexo',
      apis: %w[entreprise],
      siret: '44090956200033',
      role: 'manages_token',
      deployment_type: 'saas',
      domain: 'atexo.com',
      languages: 'Java, JavaScript',
      description: 'Éditeur de solutions de dématérialisation des marchés publics',
      allowed_ips: ['203.0.113.20', '203.0.113.21']
    )

    aiga = Editor.create!(
      name: 'Aiga',
      apis: %w[particulier],
      siret: '39825361700045',
      role: 'client_manages_token',
      deployment_type: 'on_premise',
      domain: 'aiga.fr',
      description: 'Éditeur de logiciels pour la petite enfance et les services périscolaires'
    )

    @editor.contacts.create!(role: 'technical', first_name: 'Paul', last_name: 'Martin', email: 'contact-mgdis@yopmail.com', phone: '0299000000')
    @editor.contacts.create!(role: 'dpo', first_name: 'Claire', last_name: 'Petit', email: 'dpo-mgdis@yopmail.com')
    atexo.contacts.create!(role: 'technical', email: 'contact-atexo@yopmail.com')

    create_editor_use_cases(@editor, 'api-entreprise-mgdis', setup_instructions: "1. Se connecter au portail MGDIS\n2. Administration > Connecteurs API\n3. Renseigner le jeton API Entreprise")
    create_editor_use_cases(atexo, 'api-entreprise-atexo')
    create_editor_use_cases(aiga, 'api-particulier-aiga', 'api-particulier-aiga-petite-enfance')
  end

  def create_editor_use_cases(editor, *form_uids, **attributes)
    form_uids.each do |form_uid|
      use_case = DatapassUseCase.for_form(form_uid)

      editor.use_cases.create!(
        form_uid:,
        use_case: use_case.key,
        software: editor.name,
        scopes: DatapassReferential.new(use_case.api).form(form_uid).scopes,
        **attributes
      )
    end
  end

  def create_provider_user
    user = create_user(
      email: 'user10@yopmail.com',
      first_name: 'Michel',
      last_name: 'Paul',
      provider_uids: %w[insee dgfip]
    )
    user.provider_members.create!(provider_uid: 'insee', kind: 'technical')
    user.provider_members.create!(provider_uid: 'dgfip', kind: 'other')
  end

  def create_api_entreprise_admin
    create_user(
      email: 'api-entreprise@yopmail.com',
      first_name: 'Admin',
      last_name: 'API Entreprise'
    )
  end

  def create_api_particulier_admin
    create_user(
      email: 'api-particulier@yopmail.com',
      first_name: 'Admin',
      last_name: 'API Particulier'
    )
  end

  def create_editor_delegations
    ar = AuthorizationRequest.find_by(demarche: 'api-entreprise-mgdis')
    EditorDelegation.create!(editor: @editor, authorization_request: ar) if ar
    create_editor_delegation_campaigns
  end

  def create_editor_delegation_campaigns
    marches_publics = create_delegation_campaign('Atexo', 'Collectivités du Sud', 'api-entreprise-marches-publics', 'https://www.legifrance.gouv.fr/codes/section_lc/LEGITEXT000037701019/LEGISCTA000037703587/', technical_contact_from_editor: true)
    { '21350238800019' => 'Mairie annexe Nord', '21350238800027' => 'Mairie annexe Sud', '20004182300010' => 'Agglomération du Sud' }.each { |siret, name| create_organization_open_at_insee(siret, name) }
    EditorDelegationImport::Run.call(
      editor_delegation_campaign: marches_publics,
      admin: User.find_by!(email: 'api-entreprise@yopmail.com'),
      rows: [
        { 'siret' => '21350238800019', 'contact_email' => 'achats-ville@yopmail.com', 'delegue_protection_donnees_email' => 'dpo-ville@yopmail.com', 'contact_metier_email' => 'achats-ville@yopmail.com' },
        { 'siret' => '21350238800027', 'contact_email' => 'achats-ville@yopmail.com' },
        { 'siret' => '20004182300010', 'contact_email' => 'marches-agglo@yopmail.com' }
      ]
    )

    close_organization_at_insee('21350238800027')

    create_delegation_campaign('Aiga', 'Crèches de Paris', 'api-particulier-tarification-eaje', 'https://www.caf.fr/partenaires/caf-de-paris/partenaires-locaux/petite-enfance', cadre_juridique_document_required: true)
  end

  def create_organization_open_at_insee(siret, name)
    Organization.create!(
      siret:,
      last_insee_payload_updated_at: Time.current,
      insee_payload: {
        'etablissement' => {
          'siret' => siret,
          'uniteLegale' => { 'denominationUniteLegale' => name.upcase },
          'adresseEtablissement' => { 'numeroVoieEtablissement' => '1', 'typeVoieEtablissement' => 'PL', 'libelleVoieEtablissement' => 'DE LA MAIRIE', 'codePostalEtablissement' => '35000', 'libelleCommuneEtablissement' => 'RENNES' },
          'periodesEtablissement' => [{ 'dateFin' => nil, 'dateDebut' => '2008-01-01', 'etatAdministratifEtablissement' => 'A', 'enseigne1Etablissement' => name.upcase }]
        }
      }
    )
  end

  def close_organization_at_insee(siret)
    organization = Organization.find_by!(siret:)
    organization.insee_payload['etablissement']['periodesEtablissement'][0].merge!('etatAdministratifEtablissement' => 'F', 'dateDebut' => '2025-03-31')
    organization.save!
  end

  def create_delegation_campaign(editor_name, name, datapass_form_uid, cadre_juridique_url, **settings)
    editor = Editor.find_by!(name: editor_name)
    editor.delegation_campaigns.create!(name:, api: editor.apis.first, datapass_form_uid:, cadre_juridique_url:, **settings)
  end

  def create_editor_token
    EditorToken.create!(
      id: '00000000-0000-0000-0000-000000000001',
      editor: @editor,
      iat: Time.zone.now.to_i,
      exp: 18.months.from_now.to_i
    )
  end

  def create_magic_link
    MagicLink.create!(email: @user.email)
  end

  def create_api_entreprise_token_valid
    create_token(
      %w[open_data unites_legales_etablissements_insee attestation_sociale_urssaf attestation_fiscale_dgfip],
      'entreprise',
      token_params: { id: '00000000-0000-0000-0000-000000000000', name: 'Production', creator: @user },
      demandeur: @user,
      contact_technique: @contact,
      contact_metier: @contact_metier,
      authorization_request_params: {
        intitule: 'Mairie de Lyon 2',
        description: 'Récupération automatique des informations légales et financières des entreprises pour l\'instruction des demandes de subventions par les agents habilités.',
        external_id: 102,
        status: :validated,
        validated_at: 2.weeks.ago,
        first_submitted_at: 2.weeks.ago,
        demarche: 'api-entreprise-mgdis',
        siret: '12000101100010'
      }
    )
  end

  def create_api_entreprise_recette_token
    authorization_request = AuthorizationRequest.find_by!(external_id: 102)

    authorization_request.tokens.create!(
      Token.default_create_params.merge(
        name: 'Recette',
        creator: @contact,
        exp: 20.days.from_now.to_i,
        scopes: authorization_request.scopes,
        allowed_ips: ['203.0.113.0/28']
      )
    )
  end

  def create_api_entreprise_token_archived
    create_token(
      @scopes_entreprise.sample(2),
      'entreprise',
      token_params: { archived: true },
      demandeur: @user,
      contact_technique: @contact,
      authorization_request_params: {
        intitule: 'Mairie de Strasbourg',
        external_id: 103,
        status: :validated,
        validated_at: 1.week.ago,
        first_submitted_at: 1.week.ago,
        siret: '21670482500019'
      }
    )
  end

  def create_api_entreprise_token_blacklisted
    create_token(
      @scopes_entreprise.sample(2),
      'entreprise',
      token_params: { blacklisted_at: 6.months.ago, exp: 14.months.ago },
      demandeur: @user,
      authorization_request_params: {
        intitule: 'Mairie de Paris',
        description: 'Récupération automatique des pièces justificatives des entreprises candidates dans le cadre de la passation des marchés publics.',
        external_id: 104,
        status: :validated,
        validated_at: 1.week.ago,
        first_submitted_at: 1.week.ago,
        siret: '21750001600019'
      }
    )
  end

  def create_api_entreprise_token_expired
    create_token(
      @scopes_entreprise.sample(2),
      'entreprise',
      token_params: { exp: 1.year.ago, created_at: 2.years.ago + 1.week },
      demandeur: @user,
      authorization_request_params: {
        intitule: 'Mairie de Montpellier',
        description: 'Préremplissage des informations des entreprises et associations pour les démarches en ligne des usagers de la collectivité.',
        external_id: 105,
        status: :validated,
        api: 'entreprise',
        first_submitted_at: 2.years.ago,
        validated_at: 2.years.ago + 1.week,
        siret: '21340172201787'
      }
    )
  end

  def create_api_entreprise_authorization_refused
    create_user_authorization_request_role(
      user: @user,
      authorization_request: create_authorization_request(
        api: 'entreprise',
        intitule: 'Mairie de Bruges',
        description: 'Accès aux données ouvertes permettant aux usagers de pré-remplir les informations liées à leur entreprise.',
        status: :refused,
        external_id: 106,
        first_submitted_at: 2.years.ago,
        validated_at: 2.years.ago + 1.week,
        siret: '21330075900015'
      ),
      role: 'demandeur'
    )
  end

  def create_api_entreprise_contact_technique_only
    create_token(
      @scopes_entreprise.sample(3),
      'entreprise',
      demandeur: @contact,
      contact_technique: @user,
      authorization_request_params: {
        intitule: 'Mairie de Nantes',
        description: 'Contrôle de la validité du SIRET et récupération des informations des entreprises candidates aux marchés publics.',
        external_id: 107,
        status: :validated,
        validated_at: 1.month.ago,
        first_submitted_at: 1.month.ago
      }
    )
  end

  def create_api_particulier_token_valid
    create_token(
      @scopes_particulier,
      'particulier',
      demandeur: @user,
      contact_metier: @contact,
      contact_technique: @contact,
      authorization_request_params: {
        intitule: 'Mairie de Bordeaux',
        description: 'Gestion de la tarification des services périscolaires et de restauration scolaire sur la base du quotient familial par des agents habilités.',
        external_id: 201,
        status: :validated,
        validated_at: 2.weeks.ago,
        demarche: 'api-particulier-aiga',
        first_submitted_at: 2.weeks.ago
      }
    )
  end

  def create_user(params = {})
    User.create!(params)
  end

  # rubocop:disable-next Metrics/ParameterLists
  def create_token(scopes, api, demandeur:, contact_technique: nil, contact_metier: nil, token_params: {}, authorization_request_params: {})
    authorization_request = create_authorization_request(authorization_request_params.merge(api:))

    create_user_authorization_request_role(user: demandeur, authorization_request:, role: 'demandeur')
    create_user_authorization_request_role(user: contact_technique, authorization_request:, role: 'contact_technique') if contact_technique
    create_user_authorization_request_role(user: contact_metier, authorization_request:, role: 'contact_metier') if contact_metier

    token = Token.create!(
      Token.default_create_params
        .merge(token_params)
        .merge(scopes:)
        .merge(
          authorization_request:
        )
    )

    authorization_request.update!(scopes:)

    create_access_logs_for_token(token) unless AccessLog.new.readonly?

    token
  end

  def create_access_logs_for_token(token)
    [
      Time.zone.now,
      3.hours.ago,
      1.day.ago,
      2.days.ago,
      3.days.ago,
      8.days.ago
    ].each do |timestamp|
      AccessLog.create!(
        path: '/api/v3/what/ever',
        request_id: SecureRandom.uuid,
        token:,
        timestamp:
      )
    end
  end

  def create_authorization_request(params = {})
    find_or_create_organization(params[:siret]) if params[:siret]
    AuthorizationRequest.create!(params)
  end

  def find_or_create_organization(siret)
    organization = Organization.find_by(siret:)

    return organization if organization

    Organization.create!(
      siret:,
      insee_payload: JSON.parse(Rails.root.join("spec/fixtures/insee/#{siret}.json").read)
    )
  end

  def create_user_authorization_request_role(params = {})
    UserAuthorizationRequestRole.create!(params)
  end

  # rubocop:disable-next Metrics/AbcSize
  def create_audit_notifications
    authorization_requests = AuthorizationRequest.where.not(siret: nil).includes(:tokens).limit(3)

    authorization_requests.each_with_index do |auth_request, index|
      next unless auth_request.tokens.any?

      access_logs = AccessLog.joins(:token)
        .where(tokens: { authorization_request: auth_request })
        .limit(2 + index)

      next if access_logs.empty?

      AuditNotification.create!(
        authorization_request_external_id: auth_request.external_id,
        request_id_access_logs: access_logs.pluck(:request_id),
        contact_emails: [auth_request.demandeur&.email, auth_request.contact_technique&.email].compact.uniq,
        approximate_volume: 9001 + index,
        reason: [
          'Contrôle de routine - vérification des logs d\'accès',
          'Audit sécurité - activité suspecte détectée',
          'Investigation - paramètres incorrects dans les requêtes'
        ][index % 3]
      )
    end
  end

  # rubocop:disable-next Metrics/AbcSize
  def create_admin_activities
    admin = User.find_by(email: 'api-entreprise@yopmail.com')
    particulier_admin = User.find_by(email: 'api-particulier@yopmail.com')
    token = Token.first
    editor_token = EditorToken.first
    audit = AuditNotification.first

    AdminActivity.create!([
      { name: 'impersonation_started', admin:, namespace: 'entreprise', entity: @user, created_at: 2.days.ago },
      { name: 'impersonation_stopped', admin:, namespace: 'entreprise', entity: @user, created_at: 2.days.ago + 7.minutes },
      { name: 'user_updated', admin:, namespace: 'entreprise', entity: @user,
        before_attributes: { 'provider_uids' => [] }, after_attributes: { 'provider_uids' => %w[insee] }, created_at: 30.hours.ago },
      { name: 'editor_updated', admin:, namespace: 'entreprise', entity: @editor,
        before_attributes: { 'editor_tokens_ready' => false }, after_attributes: { 'editor_tokens_ready' => true }, created_at: 26.hours.ago },
      { name: 'token_banned', admin:, namespace: 'entreprise', entity: token,
        before_attributes: { 'blacklisted_at' => nil },
        after_attributes: { 'blacklisted_at' => 1.month.from_now, 'comment' => 'Jeton compromis', 'generate_new_token' => true, 'new_token_id' => Token.where.not(id: token&.id).first&.id }, created_at: 20.hours.ago },
      { name: 'token_created', admin:, namespace: 'entreprise', entity: token,
        after_attributes: { 'exp' => token&.exp, 'scopes' => token&.scopes }, created_at: 18.hours.ago },
      { name: 'editor_token_created', admin:, namespace: 'entreprise', entity: editor_token,
        after_attributes: { 'exp' => editor_token&.exp }, created_at: 12.hours.ago },
      { name: 'audit_notification_created', admin: particulier_admin, namespace: 'particulier', entity: audit,
        after_attributes: audit&.slice('authorization_request_external_id', 'reason', 'approximate_volume') || {}, created_at: 3.hours.ago }
    ])
  end

  # rubocop:disable Lint/UselessConstantScoping
  INSEE_ENDPOINTS = %w[
    api_entreprise/v3_and_more/insee/etablissements
    api_entreprise/v3_and_more/insee/unites_legales
    api_entreprise/v3_and_more/insee/successions
  ].freeze

  INSEE_SCOPES = %w[unites_legales_etablissements_insee open_data_unites_legales_etablissements_insee].freeze

  INSEE_CONSUMERS = [
    { external_id: '50001', intitule: 'Mairie de Bruges', siret: '21330075900015', email: 'demandeur1@yopmail.com', validated_days_ago: 70 },
    { external_id: '50002', intitule: 'Mairie de Paris', siret: '21750001600019', email: 'demandeur2@yopmail.com', validated_days_ago: 35 },
    { external_id: '50003', intitule: 'Mairie de Montpellier', siret: '21340172201787', email: 'demandeur3@yopmail.com', validated_days_ago: 5 }
  ].freeze

  INSEE_PENDING_HABILITATIONS = [
    { external_id: '50100', intitule: "Conseil départemental de l'Hérault", siret: '12000101100010', status: :submitted, submitted_days_ago: 2 },
    { external_id: '50101', intitule: 'Région Occitanie', siret: '13002526500013', status: :changes_requested, submitted_days_ago: 20 },
    { external_id: '50102', intitule: 'Ville de Toulouse', siret: '21310555400017', status: :refused, submitted_days_ago: 50, validated_days_ago: nil },
    { external_id: '50103', intitule: 'Métropole de Lille', siret: '21590350200014', status: :revoked, submitted_days_ago: 80, validated_days_ago: 75 }
  ].freeze
  # rubocop:enable Lint/UselessConstantScoping

  def create_provider_dashboard_data
    return if AccessLog.new.readonly?

    INSEE_CONSUMERS.each do |attrs|
      token = create_insee_consumer(attrs)
      seed_access_logs_for(token, attrs[:validated_days_ago])
    end
    create_pending_insee_habilitations
    create_version_migration_data
  end

  def create_insee_consumer(attrs)
    user = User.find_by(email: attrs[:email]) || create_user(
      email: attrs[:email],
      first_name: 'Demandeur',
      last_name: attrs[:intitule]
    )

    submitted_at = (attrs[:validated_days_ago] + 7).days.ago

    create_token(
      INSEE_SCOPES,
      'entreprise',
      demandeur: user,
      authorization_request_params: {
        intitule: attrs[:intitule],
        external_id: attrs[:external_id],
        status: :validated,
        validated_at: attrs[:validated_days_ago].days.ago,
        first_submitted_at: submitted_at,
        siret: attrs[:siret]
      }
    )
  end

  def seed_access_logs_for(token, since_days_ago)
    since_days_ago.times do |day_offset|
      INSEE_ENDPOINTS.each do |controller|
        per_day = rand(3..15)

        per_day.times do
          AccessLog.create!(seed_access_log_attributes(token, controller, day_offset))
        end
      end
    end
  end

  def seed_access_log_attributes(token, controller, day_offset) # rubocop:disable Metrics/AbcSize
    status = %w[200 200 200 200 200 200 200 404 404 502].sample
    api_version = controller.start_with?('api_entreprise') ? 'v3' : 'v2'

    {
      timestamp: day_offset.days.ago - rand(0..23).hours - rand(0..59).minutes,
      request_id: SecureRandom.uuid,
      token:,
      authorization_request_id: token.authorization_request_model_id,
      path: "/v3/#{controller.split('/').last}/#{rand(10_000_000..99_999_999)}",
      controller:,
      status:,
      api_version:,
      duration: rand(80..1500).to_s,
      cached: rand < 0.15,
      params: { 'recipient' => '13002526500013' }
    }
  end

  def create_version_migration_data
    delegated = AuthorizationRequest.where(external_id: %w[50001 50002]).order(:external_id).to_a
    delegated.each { |authorization_request| EditorDelegation.create!(editor: @editor, authorization_request:) }
    create_user_authorization_request_role(user: @contact, authorization_request: delegated.first, role: 'contact_technique')
    seed_calls_to_current_version(delegated.last)
    seed_version_migration_campaign
  end

  def seed_version_migration_campaign
    authorization_request = AuthorizationRequest.find_by!(external_id: '50003')
    campaign = VersionMigrationCampaign.create!(
      admin: User.find_by!(email: 'api-entreprise@yopmail.com'),
      api: 'entreprise',
      endpoint_uid: 'insee/etablissements',
      endpoint_title: EndpointVersions.find('entreprise', 'insee/etablissements').title,
      subject: 'Fin de la version 3 : passez à la version 4',
      body: "Bonjour,\n\nLa version 3 sera arrêtée prochainement. Passez à la version 4.",
      created_at: 10.days.ago
    )

    campaign.notifications.create!(authorization_request:, reference: "Habilitation DataPass n° #{authorization_request.external_id}", **authorization_request.slice(:siret, :organization_name), email: authorization_request.demandeur.email, calls: { 'v3' => 120 }, created_at: campaign.created_at)
  end

  def seed_calls_to_current_version(authorization_request)
    token = authorization_request.tokens.first

    10.times { |day_offset| AccessLog.create!(seed_access_log_attributes(token, INSEE_ENDPOINTS.first, day_offset).merge(api_version: 'v4')) }
  end

  def create_pending_insee_habilitations
    INSEE_PENDING_HABILITATIONS.each do |attrs|
      create_authorization_request(
        api: 'entreprise',
        intitule: attrs[:intitule],
        external_id: attrs[:external_id],
        status: attrs[:status],
        scopes: INSEE_SCOPES,
        first_submitted_at: attrs[:submitted_days_ago].days.ago,
        validated_at: attrs[:validated_days_ago]&.days&.ago,
        siret: attrs[:siret]
      )
    end
  end
end
