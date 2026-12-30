class SecurityReview::Entry
  delegate :authorization_request, :calls_count, to: :@subject

  def initialize(subject)
    @subject = subject
  end

  def points
    @points ||= SecurityReview::POINTS.map { |point| point.new(@subject) }.select(&:pending?)
  end

  def point(key)
    points.find { |point| point.key == key }
  end

  def gravity
    SecurityReview.point_keys.index(points.first.key)
  end
end
