RSpec.describe ProviderMemberBackfillService do
  subject(:backfill) { described_class.new.perform }

  it 'makes every user attached to a provider a member of kind other, with the same access' do
    user = create(:user, provider_uids: %w[insee dgfip])
    create(:user, provider_uids: [])

    backfill

    expect(ProviderMember.pluck(:user_id, :provider_uid, :kind)).to contain_exactly([user.id, 'insee', 'other'], [user.id, 'dgfip', 'other'])
    expect(user.reload.provider_uids).to eq(%w[insee dgfip])
  end

  it 'keeps the kind of an existing member when run again' do
    member = create(:provider_member, :with_dashboard_access, kind: 'technical')

    backfill

    expect(ProviderMember.sole).to eq(member)
    expect(member.reload.kind).to eq('technical')
  end
end
