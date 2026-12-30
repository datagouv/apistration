RSpec.describe 'Admin: email to a provider during an incident', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }
  let(:insee_emails) { %w[insee-tech@example.gouv.fr insee-metier@example.gouv.fr insee-autre@example.gouv.fr] }

  before do
    ActionMailer::Base.deliveries.clear
    login_as(admin)

    { 'insee-tech@example.gouv.fr' => %w[insee technical], 'insee-metier@example.gouv.fr' => %w[insee business], 'insee-autre@example.gouv.fr' => %w[insee other], 'dgfip-tech@example.gouv.fr' => %w[dgfip technical] }.each do |email, (provider_uid, kind)|
      create(:provider_member, provider_uid:, kind:, user: create(:user, email:))
    end
  end

  it 'reviews the recipients and the message, allows a correction, then sends one email to all the members of the provider' do
    visit admin_provider_dashboards_path
    within('tbody tr', text: 'INSEE', match: :first) { click_link 'Écrire' }

    fill_in 'Objet', with: 'Incident en cours'
    fill_in 'Message', with: 'Vos API ne répondent plus.'
    click_button 'Vérifier avant envoi'

    expect(page).to have_text('insee-tech@example.gouv.fr').and have_text('insee-metier@example.gouv.fr').and have_text('Vos API ne répondent plus.')
    expect(page).to have_no_text('dgfip-tech@example.gouv.fr')
    expect(ProviderIncidentNotification.count).to eq(0)

    click_button 'Modifier'
    expect(page).to have_field('Message', with: 'Vos API ne répondent plus.')
    fill_in 'Message', with: 'Vos API ne répondent plus depuis 10h.'
    click_button 'Vérifier avant envoi'

    perform_enqueued_jobs { click_button 'Envoyer' }

    mail = ActionMailer::Base.deliveries.sole
    expect(mail.subject).to eq('Incident en cours')
    expect(mail.cc).to match_array(insee_emails)
    expect(mail.body.decoded.force_encoding('UTF-8')).to eq('Vos API ne répondent plus depuis 10h.')
    expect(page).to have_css('tbody tr', text: admin.email).and have_css('tbody tr', text: 'INSEE').and have_text('insee-tech@example.gouv.fr')
    expect(AdminActivity.last).to have_attributes(name: 'provider_incident_notified', admin:, after_attributes: hash_including('provider_uid' => 'insee', 'recipient_emails' => match_array(insee_emails)))
  end

  it 'refuses an empty message' do
    visit new_admin_provider_dashboard_incident_notification_path('insee')
    click_button 'Vérifier avant envoi'

    expect(page).to have_css('#incident-errors', text: "Renseignez l'objet").and have_css('#incident-errors', text: 'Renseignez le message')
    expect(page).to have_no_button('Envoyer')
    expect(error_announced_with('Objet')).to have_text("Renseignez l'objet", exact: true)
    expect(error_announced_with('Message')).to have_text('Renseignez le message', exact: true)
  end

  it 'offers to add a member when the provider has nobody to write to' do
    visit new_admin_provider_dashboard_incident_notification_path('infogreffe')

    expect(page).to have_link('Ajouter un membre').and have_no_field('Message')
  end

  it 'asks for a new review when the members changed since the recap' do
    review_message_to_insee
    create(:provider_member, provider_uid: 'insee', kind: 'technical', user: create(:user, email: 'new-tech@example.gouv.fr'))

    expect { click_button 'Envoyer' }.not_to change(ProviderIncidentNotification, :count)
    expect(page).to have_text('Les destinataires ont changé').and have_text('new-tech@example.gouv.fr')

    expect { click_button 'Envoyer' }.to change(ProviderIncidentNotification, :count).by(1)
  end

  it 'does not ask for a new review when only the order of the members changed' do
    review_message_to_insee
    ProviderMember.find_by!(kind: 'business').update!(kind: 'other')

    expect { click_button 'Envoyer' }.to change(ProviderIncidentNotification, :count).by(1)
  end

  it 'asks for a new review when the confirmation is aimed at another provider with the same contacts' do
    review_message_to_insee
    digest = page.find_field('recipients_digest', type: :hidden).value
    ProviderMember.where(provider_uid: 'dgfip').delete_all
    User.where(email: insee_emails).find_each { |user| create(:provider_member, provider_uid: 'dgfip', user:) }

    page.driver.submit(:post, admin_provider_dashboard_incident_notifications_path('dgfip'), { recipients_digest: digest, provider_incident_notification: { id: SecureRandom.uuid, subject: 'Incident', body: 'Panne' } })

    expect(page).to have_text('Les destinataires ont changé')
    expect(ProviderIncidentNotification.count).to eq(0)
  end

  it 'sends once when the same confirmation is submitted again' do
    review_message_to_insee
    confirmation = page.find('form[action$="/insee/incidents"]').all('input[type=hidden]', visible: :all).map { |input| [input[:name], input.value] }

    expect { click_button 'Envoyer' }.to have_enqueued_mail(APIEntreprise::ProviderIncidentMailer, :notify).once

    expect { page.driver.submit(:post, admin_provider_dashboard_incident_notifications_path('insee'), Rack::Utils.parse_nested_query(URI.encode_www_form(confirmation))) }.not_to have_enqueued_mail
    expect(page).to have_text('Cet email a déjà été envoyé')
    expect(ProviderIncidentNotification.count).to eq(1)
  end

  def error_announced_with(label)
    find_by_id(find_field(label)['aria-describedby'].split.last)
  end

  def review_message_to_insee
    visit new_admin_provider_dashboard_incident_notification_path('insee')
    fill_in 'Objet', with: 'Incident en cours'
    fill_in 'Message', with: 'Vos API ne répondent plus.'
    click_button 'Vérifier avant envoi'
  end
end
