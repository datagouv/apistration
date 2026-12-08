require 'rails_helper'

RSpec.describe UpdateBrevoContactsJob do
  let(:authorization_request) { create(:authorization_request, :with_demandeur) }

  it 'adds the contacts once Brevo answers again after a timeout' do
    stub_request(:post, BrevoAPIMocks::BREVO_CONTACTS_URL)
      .to_raise(Net::ReadTimeout).then
      .to_return(status: 201)

    perform_with_retries(described_class, authorization_request.id)

    expect(a_request(:post, BrevoAPIMocks::BREVO_CONTACTS_URL)).to have_been_made.twice
  end

  it 'keeps retrying a Brevo outage 10 times in total before letting the error reach Sentry' do
    stub_request(:post, BrevoAPIMocks::BREVO_CONTACTS_URL).to_raise(Net::ReadTimeout)

    expect { perform_with_retries(described_class, authorization_request.id) }.to raise_error(Faraday::TimeoutError)

    expect(a_request(:post, BrevoAPIMocks::BREVO_CONTACTS_URL)).to have_been_made.times(10)
  end
end
