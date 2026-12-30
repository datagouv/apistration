class DGFIP::DictionariesBackoff
  CACHE_NAMESPACE = 'dgfip'.freeze
  CACHE_KEY = 'dictionaries_unavailable'.freeze
  DURATION = 5.minutes

  def self.holding_back?
    Rails.cache.read(CACHE_KEY, namespace: CACHE_NAMESPACE).present?
  end

  def self.hold_back!
    Rails.cache.write(CACHE_KEY, true, namespace: CACHE_NAMESPACE, expires_in: DURATION)
  end

  def self.clear!
    Rails.cache.delete(CACHE_KEY, namespace: CACHE_NAMESPACE)
  end
end
