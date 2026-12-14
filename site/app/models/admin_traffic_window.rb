AdminTrafficWindow = Data.define(:key, :label, :duration, :bucket) do
  def self.all
    [
      new(key: '24h', label: '24 heures', duration: 24.hours, bucket: 'hour'),
      new(key: '7j', label: '7 jours', duration: 7.days, bucket: 'day'),
      new(key: '30j', label: '30 jours', duration: 30.days, bucket: 'day'),
      new(key: '90j', label: '90 jours', duration: 90.days, bucket: 'week')
    ]
  end

  def self.find(key)
    all.find { |window| window.key == key } || all.second
  end

  def since
    duration.ago
  end
end
