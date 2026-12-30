RSpec.describe Admin::ProviderMembers::Create, type: :organizer do
  let(:admin) { create(:user, :admin) }
  let(:provider) { APIEntreprise::Provider.find('insee') }

  def add(**params)
    described_class.call(provider:, kind: 'technical', admin:, namespace: 'entreprise', **params)
  end

  it 'gives no access to a new contact unless asked, and reports no access change' do
    expect { add(email: 'contact@example.gouv.fr', dashboard_access: false) }.not_to emit_security_event('access.provider_membership.changed')

    expect(User.find_by(email: 'contact@example.gouv.fr').provider_uids).to be_empty
  end

  it 'reports the access given to a new member' do
    user = create(:user, provider_uids: %w[dgfip])

    expect { add(email: user.email, dashboard_access: true) }.to emit_security_event('access.provider_membership.changed').with(
      actor: { email: admin.email, role: 'admin' },
      target: { type: 'user', id: user.id, email: user.email },
      details: { provider_uids: %w[dgfip insee], previous_provider_uids: %w[dgfip] }
    )
  end

  it 'keeps the access someone already had when the access box is left unticked' do
    user = create(:user, provider_uids: %w[insee])

    expect(add(email: user.email, dashboard_access: false)).to be_a_success

    expect(user.provider_members.pluck(:provider_uid)).to eq(%w[insee])
    expect(user.reload.provider_uids).to eq(%w[insee])
  end

  it 'keeps no user when the member is refused' do
    admin

    expect { add(email: 'contact@example.gouv.fr', kind: 'unknown', dashboard_access: true) }.not_to change { [User.count, ProviderMember.count, AdminActivity.count] }
  end

  it 'creates neither user nor member for an invalid email' do
    admin

    expect { add(email: 'not-an-email', dashboard_access: true) }.not_to change { [User.count, ProviderMember.count] }
  end
end
