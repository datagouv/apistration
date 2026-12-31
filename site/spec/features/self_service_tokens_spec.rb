RSpec.describe 'Self-service tokens', app: :api_entreprise do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:demandeur) { create(:user, email: 'demandeur@example.org') }
  let(:contact_technique) { create(:user, email: 'technique@example.org') }
  let(:contact_metier) { create(:user, email: 'metier@example.org', first_name: 'Camille', last_name: 'Martin') }
  let(:status) { 'validated' }
  let!(:authorization_request) do
    create(
      :authorization_request,
      :with_demandeur,
      :with_contact_technique,
      :with_contact_metier,
      demandeur:,
      contact_technique:,
      contact_metier:,
      status:,
      validated_at: 1.month.ago,
      scopes: %w[entreprises etablissements]
    )
  end

  def create_token(name:, lifetime: nil, allowed_ips: '203.0.113.10')
    visit authorization_request_path(authorization_request)
    click_on 'Créer un jeton'
    fill_in 'Nom du jeton', with: name
    select lifetime, from: 'Durée de validité' if lifetime
    fill_in 'IP autorisées', with: allowed_ips
    perform_enqueued_jobs { click_on 'Créer le jeton' }
  end

  def revoke_token(token)
    visit authorization_request_path(authorization_request)
    find("##{dom_id(token, :revocation_link)}").click
    perform_enqueued_jobs { click_on 'Révoquer le jeton' }
  end

  describe 'a contact métier creates a token' do
    before { login_as(contact_metier) }

    it 'creates a named token carrying every scope of the demande, valid 18 months by default' do
      create_token(name: 'Production')

      token = authorization_request.tokens.find_by!(name: 'Production')
      expect(page).to have_css('.fr-alert--success', text: 'Le jeton « Production » a été créé')
      expect(page).to have_css("##{dom_id(token)}", text: 'Production')
      expect(token.scopes).to eq(%w[entreprises etablissements])
      expect(token.creator).to eq(contact_metier)
      expect(Time.zone.at(token.exp)).to be_within(1.minute).of(18.months.from_now)
    end

    it 'opens the creation form with an empty name' do
      visit authorization_request_path(authorization_request)
      click_on 'Créer un jeton'

      expect(find_field('Nom du jeton').value).to be_blank
    end

    it 'creates a token valid for the chosen duration' do
      create_token(name: 'Recette', lifetime: '3 mois')

      token = authorization_request.tokens.find_by!(name: 'Recette')
      expect(Time.zone.at(token.exp)).to be_within(1.minute).of(3.months.from_now)
    end

    it 'sends a single mail to the other contacts, naming the author and the token' do
      create_token(name: 'Production')

      expect(ActionMailer::Base.deliveries.size).to eq(1)
      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to contain_exactly('demandeur@example.org', 'technique@example.org')
      expect(mail.subject).to eq("🔑 Jeton \"Production\" créé sur votre habilitation DataPass n°#{authorization_request.external_id}")
      expect(mail.text_part.decoded).to include("#{contact_metier.full_name} a créé le jeton « Production »")
    end

    it 'can reveal the value of the token' do
      create_token(name: 'Production')
      token = authorization_request.tokens.find_by!(name: 'Production')

      visit token_path(id: token.id)

      expect(page).to have_css('#' << dom_id(token, :copy_token_button))
    end
  end

  describe 'token cards' do
    let!(:production) { create(:token, authorization_request:, name: 'Production') }
    let!(:recette) { create(:token, authorization_request:, name: 'Recette') }

    before { login_as(contact_technique) }

    it 'shows each active token in its own card, with its actions' do
      visit authorization_request_path(authorization_request)

      [production, recette].each do |token|
        within(".token-card##{dom_id(token)}") do
          expect(page).to have_css("##{dom_id(token, :show)}")
          expect(page).to have_css("##{dom_id(token, :revocation_link)}")
        end
      end
    end
  end

  describe 'simplified view, shown by default' do
    let!(:token) { create(:token, authorization_request:, name: 'Production', exp: 6.months.from_now.to_i) }

    before { login_as(contact_metier) }

    it 'offers to send the token to a technical provider or to copy it into a software' do
      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_link('Le transmettre à mon prestataire', href: token_transfer_path(id: token.id))
        expect(page).to have_link('Le copier dans mon logiciel', href: token_path(id: token.id))
        expect(page).to have_no_link('Le prolonger')
      end
    end

    it 'names the token in its title, without asking to choose one' do
      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_css('h2', text: 'Que voulez-vous faire du jeton « Production » ?')
        expect(page).to have_no_css('#simple_token_choice')
      end
    end

    describe 'with several active tokens' do
      let!(:recette) { create(:token, authorization_request:, name: 'Recette', exp: 18.months.from_now.to_i) }
      let(:token_choice) { 'Vous avez 2 jetons actifs : lequel voulez-vous utiliser ?' }

      it 'asks which token to act on, the one expiring first chosen by default' do
        visit authorization_request_path(authorization_request)

        within('#simple_view') do
          expect(page).to have_select(token_choice, selected: "Production (expire le #{6.months.from_now.strftime('%d/%m/%Y')})")
          expect(page).to have_css('h2', text: 'du jeton « Production »')
          expect(page).to have_link('Le copier dans mon logiciel', href: token_path(id: token.id))
          expect(page).to have_no_link(href: token_path(id: recette.id))
        end
      end

      it 'points every tile and the title to the token chosen, without JavaScript' do
        visit authorization_request_path(authorization_request)

        within('#simple_view') do
          select "Recette (expire le #{18.months.from_now.strftime('%d/%m/%Y')})", from: token_choice
          click_on 'Choisir ce jeton'
        end

        within('#simple_view') do
          expect(page).to have_css('h2', text: 'Que voulez-vous faire du jeton « Recette » ?')
          expect(page).to have_text("Il expire le #{18.months.from_now.strftime('%d/%m/%Y')}")
          expect(page).to have_link('Le transmettre à mon prestataire', href: token_transfer_path(id: recette.id))
          expect(page).to have_link('Le copier dans mon logiciel', href: token_path(id: recette.id))
        end
      end

      it 'switches the title and the tiles as soon as another token is chosen', :js do
        visit authorization_request_path(authorization_request)

        within('#simple_view') do
          expect(page).to have_no_button('Choisir ce jeton')

          select "Recette (expire le #{18.months.from_now.strftime('%d/%m/%Y')})", from: token_choice

          expect(page).to have_css('h2', text: 'Que voulez-vous faire du jeton « Recette » ?')
          expect(page).to have_link('Le copier dans mon logiciel', href: token_path(id: recette.id))
          expect(page).to have_no_link(href: token_path(id: token.id))
        end
      end

      it 'ignores a token of another habilitation, keeping the default one' do
        foreign_token = create(:token, name: 'Ailleurs')

        visit authorization_request_path(authorization_request, token_id: foreign_token.id)

        within('#simple_view') do
          expect(page).to have_css('h2', text: 'du jeton « Production »')
          expect(page).to have_no_text('Ailleurs')
          expect(page).to have_no_link(href: token_path(id: foreign_token.id))
          expect(page).to have_link('Le copier dans mon logiciel', href: token_path(id: token.id))
        end
      end
    end

    it 'also offers to extend a token expiring within 30 days' do
      token.update!(exp: 20.days.from_now.to_i)

      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_link('Le prolonger', href: token_extension_path(id: token.id))
      end
    end

    it 'offers to extend the token expiring first when several are active' do
      token.update!(exp: 20.days.from_now.to_i)
      create(:token, authorization_request:, name: 'Recette', exp: 18.months.from_now.to_i)

      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_link('Le prolonger', href: token_extension_path(id: token.id))
        expect(page).to have_text("Il expire le #{20.days.from_now.strftime('%d/%m/%Y')}")
      end
    end

    it 'announces a revocation scheduled before the expiry, with its date' do
      token.update!(blacklisted_at: 2.days.from_now)

      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_text("Sa révocation est programmée le #{2.days.from_now.strftime('%d/%m/%Y')}")
        expect(page).to have_no_text('Il expire le')
      end
    end

    it 'announces the expiry when it comes before a scheduled revocation' do
      token.update!(exp: 5.days.from_now.to_i, blacklisted_at: 20.days.from_now)

      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_text("Il expire le #{5.days.from_now.strftime('%d/%m/%Y')}")
        expect(page).to have_no_text('révocation est programmée')
      end
    end

    it 'offers to create a token when none is active' do
      token.update!(blacklisted_at: 1.day.ago)

      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_link('Créer mon jeton')
      end
    end
  end

  describe 'naming rules' do
    before do
      login_as(demandeur)
      create(:token, authorization_request:, name: 'Production')
    end

    it 'refuses a name already used by an active token of the demande' do
      expect { create_token(name: 'Production') }.not_to change(Token, :count)

      expect(page).to have_css('#new_self_service_token .fr-alert--error', text: "Le jeton n'a pas pu être créé")
    end

    it 'keeps the creation form and its values after a refusal' do
      create_token(name: 'Production', lifetime: '6 mois')

      within('#new_self_service_token') do
        expect(page).to have_field('Nom du jeton', with: 'Production')
        expect(page).to have_field('Durée de validité', with: '6')
      end
    end

    it 'accepts the name of a revoked token' do
      authorization_request.tokens.find_by!(name: 'Production').revoke!

      expect { create_token(name: 'Production') }.to change(Token, :count).by(1)
    end

    it 'refuses a blank name' do
      expect { create_token(name: ' ') }.not_to change(Token, :count)
    end
  end

  describe 'limit of 5 active tokens' do
    before do
      login_as(demandeur)
      create_list(:token, 4, authorization_request:) { |token, index| token.name = "Jeton #{index}" }
    end

    it 'allows the fifth active token' do
      expect { create_token(name: 'Cinquième') }.to change(Token, :count).by(1)
    end

    context 'when 5 tokens are active' do
      before { create(:token, authorization_request:, name: 'Jeton 5') }

      it 'hides the creation and explains the limit' do
        visit authorization_request_path(authorization_request)

        expect(page).to have_css('#active_tokens_limit_reached', text: 'plafond de 5 jetons actifs')
        expect(page).to have_no_link('Créer un jeton')
      end

      it 'refuses a creation sent anyway' do
        page.driver.post authorization_request_tokens_path(authorization_request_id: authorization_request.id), token: { name: 'Sixième', lifetime_in_months: 18, allowed_ips_text: '203.0.113.10' }

        expect(authorization_request.tokens.active.count).to eq(5)
      end

      it 'allows a new token once one is revoked' do
        authorization_request.tokens.find_by!(name: 'Jeton 5').revoke!

        expect { create_token(name: 'Remplaçant') }.to change(Token, :count).by(1)
      end
    end
  end

  describe 'allowed IPs' do
    before { login_as(demandeur) }

    it 'refuses a token without IPs' do
      expect { create_token(name: 'Production', allowed_ips: '') }.not_to change(Token, :count)

      expect(page).to have_css('.fr-alert--error', text: 'IP autorisées doit être rempli(e)')
    end

    it 'saves the IPs of the token, fixed at its creation' do
      create_token(name: 'Production', allowed_ips: "203.0.113.10\n198.51.100.0/24")

      token = authorization_request.tokens.find_by!(name: 'Production')
      expect(token.allowed_ips_as_strings).to contain_exactly('203.0.113.10/32', '198.51.100.0/24')
      expect(page).to have_css("##{dom_id(token, :allowed_ips)}", text: '198.51.100.0/24')
    end

    context 'when the admin restricted the demande to some ranges' do
      before { create(:authorization_request_security_settings, authorization_request:, allowed_ips: ['203.0.113.0/24']) }

      it 'refuses an IP outside these ranges' do
        expect { create_token(name: 'Production', allowed_ips: '198.51.100.12') }.not_to change(Token, :count)

        expect(page).to have_css('.fr-alert--error', text: "IP autorisées doit être incluse dans les adresses IP autorisées de l'habilitation : 198.51.100.12")
        expect(page).to have_field('IP autorisées', with: '198.51.100.12')
      end

      it 'accepts an IP inside these ranges' do
        expect { create_token(name: 'Production', allowed_ips: '203.0.113.10') }.to change(Token, :count).by(1)
      end

      it 'refuses any IP when none of the ranges of the demande is valid' do
        AuthorizationRequestSecuritySettings.find_by!(authorization_request:).update_column(:allowed_ips, ['not-an-ip'])

        expect { create_token(name: 'Production', allowed_ips: '203.0.113.10') }.not_to change(Token, :count)
      end
    end
  end

  describe 'IP ranges of the habilitation, shown on its page' do
    before do
      create(:token, authorization_request:, name: 'Production')
      login_as(demandeur)
    end

    it 'shows nothing when the admin set no range' do
      visit authorization_request_path(authorization_request)

      expect(page).to have_css('#authorization_request_tokens')
      expect(page).to have_no_css('#habilitation_allowed_ips')
    end

    it 'lists the ranges in the header, next to the delivery date' do
      create(:authorization_request_security_settings, authorization_request:, allowed_ips: ['203.0.113.0/24', '198.51.100.16/28'])

      visit authorization_request_path(authorization_request)

      expect(page).to have_css('header #habilitation_allowed_ips', text: 'IP autorisées : 203.0.113.0/24 198.51.100.16/28')
    end

    it 'warns that every call is refused when none of the ranges is valid' do
      create(:authorization_request_security_settings, authorization_request:, allowed_ips: ['203.0.113.0/24'])
      AuthorizationRequestSecuritySettings.find_by!(authorization_request:).update_column(:allowed_ips, ['not-an-ip'])

      visit authorization_request_path(authorization_request)

      expect(page).to have_css('header #habilitation_allowed_ips.fr-text-default--error', text: 'tout appel à l\'API est refusé')
      expect(page).to have_css('#habilitation_allowed_ips', text: 'Demandez leur modification avec le lien ci-dessous')
      expect(page).to have_link('Demander une modification des adresses IP')

      authorization_request.update!(suspended_at: 1.hour.ago)
      visit authorization_request_path(authorization_request)

      expect(page).to have_css('#habilitation_allowed_ips a[href^="mailto:support@entreprise.api.gouv.fr"]', text: 'support@entreprise.api.gouv.fr')
    end
  end

  describe 'revocation' do
    let!(:token) { create(:token, authorization_request:, name: 'Recette') }

    before { login_as(contact_metier) }

    it 'opens the confirmation in the modal, without the page around it' do
      page.driver.header('Turbo-Frame', 'main-modal-content')
      visit token_revocation_path(id: token.id)

      expect(page).to have_css("turbo-frame#main-modal-content form##{dom_id(token, :revocation)}")
      expect(page).to have_no_css('footer')
    end

    it 'says so in the modal when the token was revoked since the page was opened' do
      token.revoke!
      page.driver.header('Turbo-Frame', 'main-modal-content')
      visit token_revocation_path(id: token.id)

      expect(page).to have_css('turbo-frame#main-modal-content #token_modal_denial', text: "Cette action n'est plus possible")
      expect(page).to have_no_css('footer')
    end

    it 'labels the confirmation button' do
      visit authorization_request_path(authorization_request)
      find("##{dom_id(token, :revocation_link)}").click

      expect(page).to have_button('Révoquer le jeton', class: 'fr-btn')
      expect(page).to have_no_button(class: 'fr-icon-close-circle-line')
    end

    it 'revokes the token and lists it with the inactive ones' do
      revoke_token(token)

      expect(token.reload).to be_blacklisted
      expect(page).to have_css('.fr-alert--success', text: 'Le jeton « Recette » a été révoqué')
      expect(page).to have_no_css(".token-card##{dom_id(token)}")
      within("#inactive_tokens tr##{dom_id(token)}") do
        expect(page).to have_text('Révoqué')
        expect(page).to have_css("##{dom_id(token, :stats_link)}")
      end
    end

    it 'sends a single mail to the other contacts' do
      revoke_token(token)

      expect(ActionMailer::Base.deliveries.size).to eq(1)
      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to contain_exactly('demandeur@example.org', 'technique@example.org')
      expect(mail.text_part.decoded).to include("#{contact_metier.full_name} a révoqué le jeton « Recette »")
    end
  end

  describe 'extension of a token expiring within 90 days' do
    let!(:token) { create(:token, authorization_request:, name: 'Production', exp: 20.days.from_now.to_i, days_left_notification_sent: [30]) }

    before { login_as(contact_metier) }

    def extend_token(lifetime)
      visit authorization_request_path(authorization_request)
      find("##{dom_id(token, :extension_link)}").click
      select lifetime, from: "Nouvelle durée de validité, à partir d'aujourd'hui"
      perform_enqueued_jobs { click_on 'Prolonger le jeton' }
    end

    it 'reminds to check the demande on DataPass' do
      visit authorization_request_path(authorization_request)
      find("##{dom_id(token, :extension_link)}").click

      expect(page).to have_text('vérifiez que votre habilitation est toujours à jour')
      expect(page).to have_link(href: datapass_authorization_request_url(authorization_request))
    end

    it 'extends the same token for the chosen lifetime and resets its expiration notices' do
      extend_token('6 mois')

      expect(Time.zone.at(token.reload.exp)).to be_within(1.minute).of(6.months.from_now)
      expect(token.days_left_notification_sent).to be_empty
      expect(page).to have_css('.fr-alert--success', text: 'Le jeton « Production » est prolongé')
    end

    it 'tells the other contacts' do
      extend_token('18 mois')

      expect(ActionMailer::Base.deliveries.size).to eq(1)
      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to contain_exactly('demandeur@example.org', 'technique@example.org')
      expect(mail.text_part.decoded).to include("#{contact_metier.full_name} a prolongé le jeton « Production »")
    end

    it 'is not offered for a token expiring in more than 90 days' do
      token.update!(exp: 100.days.from_now.to_i)

      visit authorization_request_path(authorization_request)

      expect(page).to have_css("##{dom_id(token)}")
      expect(page).to have_no_css("##{dom_id(token, :extension_link)}")
    end

    it 'keeps showing the current expiration when the chosen lifetime would shorten it' do
      travel_to(Time.zone.local(2027, 1, 31, 12)) do
        token.update!(exp: Time.zone.local(2027, 4, 30, 18).to_i)

        login_as(contact_metier)
        extend_token('3 mois')

        expect(page).to have_text("Le jeton « Production » n'a pas pu être prolongé")
        expect(page).to have_text('Ce jeton expire le 30/04/2027 à 18h00')
        expect(token.reload.exp).to eq(Time.zone.local(2027, 4, 30, 18).to_i)
      end
    end

    it 'is neither offered nor accepted for a token whose revocation is scheduled' do
      token.update!(blacklisted_at: 10.days.from_now)

      visit authorization_request_path(authorization_request)
      expect(page).to have_css("##{dom_id(token)}")
      expect(page).to have_no_css("##{dom_id(token, :extension_link)}")

      page.driver.post token_extend_path(id: token.id), token: { lifetime_in_months: 18 }

      expect(token.reload.exp).to be < 30.days.from_now.to_i
    end

    it 'is refused for an expired token while another token of the demande is active, even one whose revocation is scheduled' do
      token.update!(exp: 1.day.ago.to_i)
      create(:token, authorization_request:, name: 'Recette', exp: 18.months.from_now.to_i, blacklisted_at: 10.days.from_now)

      page.driver.post token_extend_path(id: token.id), token: { lifetime_in_months: 18 }

      expect(token.reload.exp).to be < Time.zone.now.to_i
    end

    it 'is refused on an archived demande' do
      authorization_request.archive!

      page.driver.post token_extend_path(id: token.id), token: { lifetime_in_months: 18 }

      expect(token.reload.exp).to be < 30.days.from_now.to_i
    end
  end

  describe 'extension of an expired token, the demande having no active token' do
    let!(:token) { create(:token, authorization_request:, name: 'Production', exp: 148.days.ago.to_i) }

    before { login_as(contact_metier) }

    def post_extension(token)
      perform_enqueued_jobs { page.driver.post token_extend_path(id: token.id), token: { lifetime_in_months: 12 } }
    end

    it 'warns that the token is expired and offers to extend it, in both views' do
      visit authorization_request_path(authorization_request)

      within('#simple_view') do
        expect(page).to have_css('.fr-alert--warning', text: 'Votre jeton est périmé')
        expect(page).to have_link('Étendre mon jeton', href: token_extension_path(id: token.id))
        expect(page).to have_link('Créer un jeton')
      end
      within('#authorization_request_tokens') do
        expect(page).to have_css('.fr-alert--warning', text: 'Votre jeton est périmé')
        expect(page).to have_css("##{dom_id(token)}", text: 'Production')
        expect(page).to have_link('Étendre mon jeton', href: token_extension_path(id: token.id))
        expect(page).to have_no_css('#habilitation_no_token')
        expect(page).to have_no_css('#inactive_tokens')
      end
    end

    it 'extends it from the simple view, tells the other contacts and traces the prolongation' do
      visit authorization_request_path(authorization_request)
      find("##{dom_id(token, :simple_extend)}").click

      expect(page).to have_text('Ce jeton a expiré le')
      select '12 mois', from: "Nouvelle durée de validité, à partir d'aujourd'hui"

      expect { perform_enqueued_jobs { click_on 'Prolonger le jeton' } }.to emit_security_event('token.api_token.prolonged')

      expect(token.reload).to be_active
      expect(Time.zone.at(token.exp)).to be_within(1.minute).of(12.months.from_now)
      expect(page).to have_css('.fr-alert--success', text: 'Le jeton « Production » est prolongé')
      expect(page).to have_no_text('Votre jeton est périmé')
      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to contain_exactly('demandeur@example.org', 'technique@example.org')
      expect(mail.text_part.decoded).to include("#{contact_metier.full_name} a prolongé le jeton « Production »")
    end

    it 'offers nothing for a revoked token, keeping it with the inactive ones' do
      token.update!(blacklisted_at: 100.days.ago)

      visit authorization_request_path(authorization_request)

      expect(page).to have_css("#inactive_tokens ##{dom_id(token)}")
      expect(page).to have_no_text('Votre jeton est périmé')
      expect(page).to have_no_link('Étendre mon jeton')
    end

    it 'offers nothing on a demande closed to token creation' do
      authorization_request.update!(status: 'archived')

      visit authorization_request_path(authorization_request)

      expect(page).to have_css('#authorization_request_tokens .fr-alert--info')
      expect(page).to have_no_text('Votre jeton est périmé')
      expect(page).to have_no_link('Étendre mon jeton')
    end

    it 'makes the token active again for the chosen lifetime, counted from today, with the current scopes of the demande' do
      token.update!(scopes: %w[entreprises])

      post_extension(token)

      expect(token.reload).to be_active
      expect(Time.zone.at(token.exp)).to be_within(1.minute).of(12.months.from_now)
      expect(token.scopes).to match_array(%w[entreprises etablissements])
    end

    it 'only extends the token that expired last when several have expired' do
      older = create(:token, authorization_request:, name: 'Ancien', exp: 160.days.ago.to_i)

      post_extension(older)
      expect(older.reload).to be_expired

      post_extension(token)
      expect(token.reload).to be_active
    end

    it 'is neither offered nor accepted once the token expired more than 6 months ago' do
      token.update!(exp: (Token::EXPIRED_EXTENSION_LIMIT + 1.day).ago.to_i)

      visit authorization_request_path(authorization_request)
      expect(page).to have_css('#habilitation_no_token')
      expect(page).to have_no_link('Étendre mon jeton')

      post_extension(token)
      expect(token.reload).to be_expired
    end

    it 'is refused for a revoked token, even when it was revoked after its expiry' do
      token.update!(blacklisted_at: 100.days.ago)

      post_extension(token)

      expect(token.reload).to be_expired
    end

    it 'skips a revoked token to extend the last one expired without revocation' do
      create(:token, authorization_request:, name: 'Révoqué', exp: 10.days.ago.to_i, blacklisted_at: 20.days.ago)

      post_extension(token)

      expect(token.reload).to be_active
    end

    %w[revoked archived].each do |closed_status|
      it "is refused once the demande is #{closed_status}" do
        authorization_request.update!(status: closed_status)

        post_extension(token)

        expect(token.reload).to be_expired
      end
    end

    it 'is refused on a demande never validated, though visible to its contacts' do
      authorization_request.update!(validated_at: nil)

      post_extension(token)

      expect(token.reload).to be_expired
    end

    it 'is refused to a user who is not a contact of the demande' do
      login_as(create(:user))

      post_extension(token)

      expect(token.reload).to be_expired
    end
  end

  describe 'expiration notices of a token issued for 3 months' do
    before { login_as(contact_metier) }

    def sweep_expiration_notices
      ActionMailer::Base.deliveries.clear
      perform_enqueued_jobs { TokenExpirationNoticeJob.perform_now }
      ActionMailer::Base.deliveries.map(&:subject)
    end

    it 'skips the 90 days notice right after the creation, then sends the 60 days one' do
      travel_to(Time.zone.local(2026, 12, 1, 10)) do
        create_token(name: 'Recette', lifetime: '3 mois')

        expect(sweep_expiration_notices).to be_empty
      end

      travel_to(Time.zone.local(2027, 1, 1, 10)) do
        expect(sweep_expiration_notices).to be_present.and all(include('60 jours'))
      end
    end

    it 'skips the 90 days notice right after an extension' do
      token = create(:token, authorization_request:, name: 'Production', exp: Time.zone.local(2026, 12, 20).to_i, days_left_notification_sent: [30])

      travel_to(Time.zone.local(2026, 12, 1, 10)) do
        visit authorization_request_path(authorization_request)
        find("##{dom_id(token, :extension_link)}").click
        select '3 mois', from: "Nouvelle durée de validité, à partir d'aujourd'hui"
        perform_enqueued_jobs { click_on 'Prolonger le jeton' }

        expect(sweep_expiration_notices).to be_empty
      end
    end
  end

  describe 'a demande where tokens cannot be created' do
    before { login_as(demandeur) }

    %w[revoked archived].each do |closed_status|
      context "when the demande is #{closed_status}" do
        let(:status) { closed_status }

        it 'hides the creation and refuses it' do
          visit authorization_request_path(authorization_request)

          expect(page).to have_css('#authorization_request_tokens .fr-alert--info')
          expect(page).to have_no_link('Créer un jeton')

          page.driver.post authorization_request_tokens_path(authorization_request_id: authorization_request.id), token: { name: 'Production', lifetime_in_months: 18, allowed_ips_text: '203.0.113.10' }

          expect(authorization_request.tokens.count).to eq(0)
        end
      end
    end
  end

  describe 'a refused demande, hidden from its contacts' do
    let(:status) { 'refused' }
    let!(:token) { create(:token, authorization_request:, name: 'Recette', exp: 20.days.from_now.to_i) }

    before do
      authorization_request.update!(intitule: 'Demande refusée')
      login_as(demandeur)
    end

    it 'shows neither its revocation nor its extension page' do
      visit token_revocation_path(id: token.id)
      expect(page).to have_css('.fr-alert--error')
      expect(page).to have_no_text('Demande refusée')

      visit token_extension_path(id: token.id)
      expect(page).to have_css('.fr-alert--error')
      expect(page).to have_no_text('Demande refusée')
    end
  end

  describe 'a user who is not a contact of the demande' do
    let(:stranger) { create(:user) }
    let!(:token) { create(:token, authorization_request:, name: 'Recette') }

    before { login_as(stranger) }

    it 'can neither create nor revoke a token' do
      page.driver.post authorization_request_tokens_path(authorization_request_id: authorization_request.id), token: { name: 'Intrus', lifetime_in_months: 18, allowed_ips_text: '203.0.113.10' }
      page.driver.post token_revoke_path(id: token.id)

      expect(authorization_request.tokens.count).to eq(1)
      expect(token.reload).not_to be_blacklisted
    end
  end

  describe 'on API Particulier', app: :api_particulier do
    let!(:authorization_request) do
      create(:authorization_request, :with_demandeur, :with_contact_technique, demandeur:, contact_technique:, api: 'particulier', status: 'validated', validated_at: 1.month.ago, scopes: %w[cnaf_quotient_familial])
    end

    before { login_as(contact_technique) }

    it 'lets a contact create, then revoke, a named token' do
      visit api_particulier_authorization_request_path(id: authorization_request.id)
      click_on 'Créer un jeton'
      fill_in 'Nom du jeton', with: 'Production'
      fill_in 'IP autorisées', with: '203.0.113.10'
      perform_enqueued_jobs { click_on 'Créer le jeton' }

      token = authorization_request.tokens.find_by!(name: 'Production')
      expect(ActionMailer::Base.deliveries.last.html_part.decoded).to include('particulier')

      find("##{dom_id(token, :revocation_link)}").click
      click_on 'Révoquer le jeton'

      expect(token.reload).to be_blacklisted
    end

    it 'lets a contact extend the expired token of a demande left without active token' do
      token = create(:token, authorization_request:, name: 'Production', exp: 148.days.ago.to_i)

      visit api_particulier_authorization_request_path(id: authorization_request.id)
      expect(page).to have_css('#simple_view .fr-alert--warning', text: 'Votre jeton est périmé')
      find("##{dom_id(token, :simple_extend)}").click
      perform_enqueued_jobs { click_on 'Prolonger le jeton' }

      expect(token.reload).to be_active
    end
  end
end
