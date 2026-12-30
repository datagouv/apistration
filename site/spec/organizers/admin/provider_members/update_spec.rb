RSpec.describe Admin::ProviderMembers::Update, type: :organizer do
  let(:admin) { create(:user, :admin) }

  it 'removes the access unticked on a member and reports it, keeping the one to other providers' do
    user = create(:user, provider_uids: %w[dgfip insee])
    member = create(:provider_member, user:, provider_uid: 'insee')

    expect { described_class.call(member:, admin:, namespace: 'entreprise', kind: member.kind, dashboard_access: false) }.to emit_security_event('access.provider_membership.changed').with(
      actor: { email: admin.email, role: 'admin' },
      target: { type: 'user', id: user.id, email: user.email },
      details: { provider_uids: %w[dgfip], previous_provider_uids: %w[dgfip insee] }
    )

    expect(user.reload.provider_uids).to eq(%w[dgfip])
    expect(ProviderMember).to exist(member.id)
  end
end
