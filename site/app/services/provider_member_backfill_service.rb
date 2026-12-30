class ProviderMemberBackfillService
  def initialize(executor: ActiveRecord::Base.connection)
    @executor = executor
  end

  def perform
    @executor.execute(<<~SQL.squish)
      INSERT INTO provider_members (user_id, provider_uid, kind, created_at, updated_at)
      SELECT DISTINCT users.id, provider_uid, 'other', now(), now()
      FROM users, unnest(users.provider_uids) AS provider_uid
      ON CONFLICT (user_id, provider_uid) DO NOTHING
    SQL
  end
end
