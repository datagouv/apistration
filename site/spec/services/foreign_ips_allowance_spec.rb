RSpec.describe ForeignIpsAllowance do
  subject(:allowance) { described_class.new(admin:) }

  let(:admin) { create(:user, :admin) }
  let(:authorization_request) { create(:authorization_request, external_id: '46238') }

  it 'lets the habilitation call from abroad in the name of the admin, with the journal entry and the CISRT event of the back office' do
    authorization_request

    expect { expect(allowance.allow('46238')).to eq(:allowed) }.to change(AdminActivity, :count).by(1).and(
      emit_security_event('access.authorization_request_security.changed')
    )

    expect(authorization_request.reload.security_settings.allow_foreign_ips).to be true
    expect(AdminActivity.last).to have_attributes(admin:, entity: authorization_request, namespace: authorization_request.api)
    expect(TelexEntry.sole.namespace).to eq(authorization_request.api)
  end

  it 'keeps the other security settings of the habilitation' do
    settings = { allowed_ips: ['203.0.113.0/24'], rate_limit_per_minute: 30, accept_same_siren_recipients: true, throttle_overrides: { 'gip_mds' => { 'limit' => 100, 'period' => 60 } } }
    create(:authorization_request_security_settings, authorization_request:, **settings)

    allowance.allow('46238')

    expect(authorization_request.reload.security_settings).to have_attributes(allow_foreign_ips: true, **settings)
  end

  it 'does nothing on a habilitation already allowed, so that the task can run twice' do
    create(:authorization_request_security_settings, authorization_request:, allow_foreign_ips: true)

    expect { expect(allowance.allow('46238')).to eq(:already_allowed) }.not_to change(AdminActivity, :count)
  end

  it 'reports an unknown DataPass id' do
    expect(allowance.allow('0')).to eq(:not_found)
  end
end
