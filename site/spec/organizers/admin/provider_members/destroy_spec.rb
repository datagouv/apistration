RSpec.describe Admin::ProviderMembers::Destroy, type: :organizer do
  let(:admin) { create(:user, :admin) }

  it 'reports the access removed with the member, keeping the one to other providers' do
    user = create(:user, provider_uids: %w[dgfip insee])
    member = create(:provider_member, user:, provider_uid: 'insee')

    expect { described_class.call(member:, admin:, namespace: 'entreprise') }.to emit_security_event('access.provider_membership.changed').with(
      actor: { email: admin.email, role: 'admin' },
      target: { type: 'user', id: user.id, email: user.email },
      details: { provider_uids: %w[dgfip], previous_provider_uids: %w[dgfip insee] }
    )
  end
end
