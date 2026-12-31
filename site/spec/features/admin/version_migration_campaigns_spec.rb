RSpec.describe 'Admin: email to the callers of old versions', app: :api_entreprise do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers
  include VersionMigrationHelpers

  let(:endpoint_uid) { 'insee/etablissements' }
  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:editor, name: 'Éditeur Alpha') }

  before do
    Rails.cache.clear
    ActionMailer::Base.deliveries.clear
    login_as(admin)
  end

  after { Rails.cache.clear }

  def list_callers
    VersionUsageJob.perform_now('entreprise', endpoint_uid)
    visit admin_version_migrations_path(endpoint_uid:)
  end

  def write(subject: 'Fin de la version 3', body: 'Passez à la version 4.')
    click_on "Rédiger l'email"
    fill_in 'Objet', with: subject
    fill_in 'Message', with: body
    click_on 'Vérifier avant envoi'
  end

  def send_all
    perform_enqueued_jobs { find('input[type=submit][value^="Envoyer l"]').click }
  end

  def mails
    deliveries = ActionMailer::Base.deliveries
    expect(deliveries.flat_map(&:to)).to match_array(deliveries.flat_map(&:to).uniq)

    deliveries.to_h { |mail| [mail.to.sole, mail.text_part.decoded.force_encoding('UTF-8')] }
  end

  def confirmation_fields
    page.find('form[action$="/emails-de-migration"]').all('input[type=hidden]', visible: :all).map { |input| [input[:name], input.value] }
  end

  def confirm(fields)
    page.driver.submit(:post, admin_version_migration_campaigns_path, Rack::Utils.parse_nested_query(URI.encode_www_form(fields)))
  end

  it 'unticks a group, sets a person aside, reviews the email, then sends it', :js do
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    create(:editor_contact, editor:, email: 'integration@alpha.fr')
    other_editor = create(:editor, name: 'Éditeur Bêta')
    create(:editor_contact, editor: other_editor, email: 'support@beta.fr')
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'), count: 3)
    calls(habilitation('102', delegated_to: other_editor, technique: 'web@bourg.fr'))
    calls(habilitation('103', technique: 'web@commune.fr'))
    list_callers

    expect(page).to have_text('6 personnes sélectionnées')
    find('label', text: 'contacts des habilitations, Éditeur Alpha').click
    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integration@alpha.fr').click
    expect(page).to have_text('4 personnes sélectionnées')
    expect(find_field(type: 'checkbox', name: 'targets[]', with: "editeur-#{editor.id}", visible: :all)).to match_css(':indeterminate')

    write
    expect(find_by_id('sending-summary')).to have_text('4 emails à envoyer')
    expect(page).to have_no_text('dsi@ville.fr').and have_no_text('integration@alpha.fr')
    expect(ActionMailer::Base.deliveries).to be_empty

    click_on 'Modifier le message'
    fill_in 'Message', with: 'Passez à la version 4 avant mars.'
    click_on 'Vérifier avant envoi'
    click_on 'Envoyer les 4 emails'
    expect(page).to have_text('Envoi en cours à 4 personnes')
    perform_enqueued_jobs

    expect(mails.keys).to contain_exactly('support@alpha.fr', 'support@beta.fr', 'web@bourg.fr', 'web@commune.fr')
    expect(mails.values).to all(include('Passez à la version 4 avant mars.'))

    click_on 'Fin de la version 3'
    expect(page).to have_text('web@commune.fr').and have_text('n° 103').and have_text(admin.email)
    expect(AdminActivity.last).to have_attributes(name: 'version_migration_notified', admin:, after_attributes: { 'endpoint_uid' => endpoint_uid, 'subject' => 'Fin de la version 3', 'people_count' => 4, 'authorization_requests_count' => 3 })
  end

  it 'does not write to a person set aside who also appears under another editor', :js do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    [editor, other_editor].each { |one_editor| create(:editor_contact, editor: one_editor, email: 'integrateur@commun.fr') }
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'))
    calls(habilitation('102', delegated_to: other_editor, technique: 'web@bourg.fr'))
    list_callers

    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integrateur@commun.fr').click
    expect(page).to have_text('2 personnes sélectionnées')
    write

    expect(find_by_id('sending-summary')).to have_text('2 emails à envoyer')
    expect(page).to have_no_text('integrateur@commun.fr')
  end

  it 'sends one email per person, listing only their own habilitations' do
    create(:editor_contact, editor:, email: 'Support@Alpha.fr')
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'), count: 3)
    calls(habilitation('102', delegated_to: editor, technique: 'support@alpha.fr'))
    calls(habilitation('103', technique: 'support@alpha.fr'), count: 2)
    list_callers
    write
    send_all

    expect(mails.transform_values { |text| text.scan(/n° (\d+)/).flatten }).to eq('Support@Alpha.fr' => %w[101 103 102], 'dsi@ville.fr' => %w[101])
    expect(mails['dsi@ville.fr']).to match(/v3\p{Space}:\p{Space}3/)
  end

  it 'writes once to each person of the two editors of a habilitation, and files them under their own editor' do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    create(:editor_contact, editor: other_editor, email: 'support@beta.fr')
    authorization_request = habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr')
    create(:editor_delegation, editor: other_editor, authorization_request:)
    calls(authorization_request)
    list_callers
    write
    send_all

    expect(mails.keys).to contain_exactly('support@alpha.fr', 'support@beta.fr', 'dsi@ville.fr')
    expect(mails.values.map { |text| text.scan('n° 101').size }).to eq([1, 1, 1])
    expect(VersionMigrationNotification.find_by!(email: 'support@alpha.fr').editor).to eq(editor)
    expect(VersionMigrationNotification.find_by!(email: 'support@beta.fr').editor).to eq(other_editor)
  end

  it 'blocks a habilitation for 30 days once one of its contacts was written to' do
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    authorization_request = habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr')
    calls(authorization_request)
    notification = create(:version_migration_notification, authorization_request:, email: 'support@alpha.fr', created_at: 29.days.ago)
    list_callers

    expect(page).to have_css('#callers-blocked', text: '1 habilitation')
    expect(page).to have_text(:all, "bloquée jusqu'au #{I18n.l((notification.created_at + 30.days).to_date)}")
    expect(page).to have_no_button("Rédiger l'email")

    notification.update!(created_at: 31.days.ago)
    visit current_url
    write
    send_all

    expect(mails.keys).to contain_exactly('support@alpha.fr', 'dsi@ville.fr')
  end

  it 'leaves a blocked habilitation out of the email of a person who has others, whatever its editor became' do
    blocked = habilitation('101', technique: 'dsi@ville.fr')
    create(:version_migration_notification, authorization_request: blocked, editor:)
    calls(blocked)
    calls(habilitation('102', technique: 'dsi@ville.fr'))
    list_callers
    write
    send_all

    expect(mails['dsi@ville.fr']).to include('n° 102')
    expect(mails['dsi@ville.fr']).not_to include('n° 101')
  end

  it 'does not block a habilitation for the email of another sheet' do
    authorization_request = habilitation('101', technique: 'dsi@ville.fr')
    calls(authorization_request)
    create(:version_migration_notification, authorization_request:, campaign: create(:version_migration_campaign, endpoint_uid: 'insee/unites_legales'))
    list_callers

    expect(page).to have_no_css('#callers-blocked')
  end

  it 'asks for a new review when the recipients changed since the recap' do
    calls(habilitation('101', technique: 'dsi@ville.fr'))
    delegated = habilitation('102', technique: 'web@commune.fr')
    calls(delegated)
    list_callers
    write
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    create(:editor_delegation, editor:, authorization_request: delegated)

    expect { click_on 'Envoyer les 2 emails' }.not_to change(VersionMigrationCampaign, :count)
    expect(page).to have_text('Les destinataires ont changé')
    expect(find_by_id('left-out')).to have_text('1 habilitation')
    expect(page).to have_text('dsi@ville.fr').and have_no_text('web@commune.fr')
  end

  it 'asks for a new review when an address changed since the recap, for as many recipients' do
    contact = create(:editor_contact, editor:, email: 'support@alpha.fr')
    calls(habilitation('101', delegated_to: editor))
    list_callers
    write
    contact.update!(email: 'inconnu@alpha.fr')

    expect { click_on "Envoyer l'email" }.not_to have_enqueued_mail
    expect(page).to have_text('Les destinataires ont changé').and have_text('inconnu@alpha.fr')
  end

  it 'asks for a new review when another admin wrote to some of them meanwhile' do
    written_meanwhile = habilitation('101', technique: 'dsi@ville.fr')
    calls(written_meanwhile)
    calls(habilitation('102', technique: 'web@commune.fr'))
    list_callers
    write
    create(:version_migration_notification, authorization_request: written_meanwhile)

    expect { click_on 'Envoyer les 2 emails' }.not_to have_enqueued_mail
    expect(page).to have_text('Les destinataires ont changé').and have_no_text('dsi@ville.fr')

    send_all
    expect(mails.keys).to eq(['web@commune.fr'])
  end

  it 'sends once when the same confirmation is submitted again' do
    calls(habilitation('101', technique: 'dsi@ville.fr'))
    list_callers
    write
    fields = confirmation_fields

    expect { click_on "Envoyer l'email" }.to have_enqueued_mail(APIEntreprise::VersionMigrationMailer, :notify).once
    expect { confirm(fields) }.not_to have_enqueued_mail
    expect(page).to have_text('Cet email a déjà été envoyé')
    expect(VersionMigrationCampaign.count).to eq(1)
  end

  it 'refuses calls counted more than 24 hours ago, and keeps the message' do
    calls(habilitation('101', technique: 'dsi@ville.fr'))
    list_callers
    write
    Rails.cache.clear

    expect { click_on "Envoyer l'email" }.to have_enqueued_job(VersionUsageJob).once
    expect(page).to have_css('#usage-expired')
    expect(page).to have_field('Message', with: 'Passez à la version 4.')
    expect(VersionMigrationCampaign.count).to eq(0)

    perform_enqueued_jobs(only: VersionUsageJob)
    click_on 'Vérifier avant envoi'
    expect(page).to have_button("Envoyer l'email")
  end

  it 'asks to tick a group when none is' do
    calls(habilitation('101', technique: 'dsi@ville.fr'))
    list_callers
    uncheck(option: 'habilitations-sans-editeur')
    click_on "Rédiger l'email"

    expect(page).to have_css('#without-recipient')
    expect(page).to have_field(type: 'checkbox', name: 'targets[]', with: 'habilitations-sans-editeur', checked: false, visible: :all)
  end

  it 'keeps the ticks and the message when going back to change the recipients', :js do
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    create(:editor_contact, editor:, email: 'integration@alpha.fr')
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'))
    calls(habilitation('102', technique: 'web@commune.fr'))
    list_callers
    find('label', text: 'contacts des habilitations, Éditeur Alpha').click
    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integration@alpha.fr').click
    write
    click_on 'Modifier le message'
    click_on 'Changer les destinataires'

    expect(page).to have_text('2 personnes sélectionnées')
    find('label', text: 'contacts des habilitations, Éditeur Alpha').click
    expect(page).to have_text('3 personnes sélectionnées')
    click_on "Rédiger l'email"
    expect(page).to have_field('Message', with: 'Passez à la version 4.')
    click_on 'Vérifier avant envoi'
    expect(find_by_id('sending-summary')).to have_text('3 emails à envoyer')
    expect(page).to have_no_text('integration@alpha.fr')
  end

  it 'keeps a person set aside when a group they also belong to is ticked again', :js do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    [editor, other_editor].each { |one_editor| create(:editor_contact, editor: one_editor, email: 'integrateur@commun.fr') }
    create(:editor_contact, editor: other_editor, email: 'support@beta.fr')
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'))
    calls(habilitation('102', delegated_to: other_editor, technique: 'web@bourg.fr'))
    list_callers
    find('label', text: "contacts de l'éditeur, Éditeur Bêta").click
    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integrateur@commun.fr').click
    find('label', text: "contacts de l'éditeur, Éditeur Bêta").click
    write

    expect(page).to have_text('support@beta.fr').and have_no_text('integrateur@commun.fr')
  end

  it 'keeps a group unticked after going back, even when its only person was also set aside', :js do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    [editor, other_editor].each { |one_editor| create(:editor_contact, editor: one_editor, email: 'integrateur@commun.fr') }
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'))
    calls(habilitation('102', delegated_to: other_editor, technique: 'web@bourg.fr'))
    list_callers
    find('label', text: "contacts de l'éditeur, Éditeur Bêta").click
    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integrateur@commun.fr').click
    click_on "Rédiger l'email"
    click_on 'Changer les destinataires'
    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integrateur@commun.fr').click

    expect(find("input[value='editeur-#{editor.id}']", visible: :all)).to be_checked
    expect(find("input[value='editeur-#{other_editor.id}']", visible: :all)).not_to be_checked
  end

  it 'ticks a group again after going back when its only person, set aside elsewhere, is brought back', :js do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    [editor, other_editor].each { |one_editor| create(:editor_contact, editor: one_editor, email: 'integrateur@commun.fr') }
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'))
    calls(habilitation('102', delegated_to: other_editor, technique: 'web@bourg.fr'))
    list_callers
    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integrateur@commun.fr').click
    click_on "Rédiger l'email"
    click_on 'Changer les destinataires'
    expect(page).to have_text('2 personnes sélectionnées')
    click_on 'Voir le détail : Éditeur Alpha'
    find('label', text: 'integrateur@commun.fr').click

    expect(page).to have_text('3 personnes sélectionnées')
    expect(find("input[value='editeur-#{other_editor.id}']", visible: :all)).to be_checked
  end

  it 'refuses calls that a long count left in the cache past 24 hours' do
    calls(habilitation('101', technique: 'dsi@ville.fr'))
    list_callers
    write
    allow_any_instance_of(VersionMigration::Usage).to receive(:read).and_wrap_original do |original, kind| # rubocop:disable RSpec/AnyInstance
      original.call(kind).then { |stored| kind == :result ? stored.merge(computed_at: 25.hours.ago) : stored }
    end

    expect { click_on "Envoyer l'email" }.not_to change(VersionMigrationCampaign, :count)
    expect(page).to have_css('#usage-expired')
  end

  it 'refuses an empty message' do
    calls(habilitation('101', technique: 'dsi@ville.fr'))
    list_callers
    write(subject: '', body: '')

    expect(page).to have_css('#campaign-errors', text: "Renseignez l'objet").and have_css('#campaign-errors', text: 'Renseignez le message')
    expect(page).to have_no_button("Envoyer l'email")
  end

  it 'never writes to an address the server did not find itself' do
    calls(habilitation('101', technique: 'dsi@ville.fr'))
    list_callers
    write
    confirm([*confirmation_fields, ['targets[]', 'pirate@example.com'], ['email', 'pirate@example.com']])
    perform_enqueued_jobs

    expect(mails.keys).to eq(['dsi@ville.fr'])
  end

  it 'is closed to users who are not admins' do
    login_as(create(:user))

    [admin_version_migration_campaigns_path, admin_version_migration_campaign_path(create(:version_migration_campaign))].each do |path|
      visit path
      expect(page).to have_current_path(root_path)
    end
  end
end
