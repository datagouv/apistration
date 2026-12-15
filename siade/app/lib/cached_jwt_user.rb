class CachedJwtUser
  FRESHNESS = 10.seconds

  attr_reader :user, :fetched_at

  def initialize(user, fetched_at: Time.zone.now)
    @user = user
    @fetched_at = fetched_at
  end

  def fresh?
    fetched_at > FRESHNESS.ago
  end
end
