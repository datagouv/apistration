class SecurityReview::Problem
  def self.key
    name.demodulize.underscore
  end

  delegate :key, to: :class

  def initialize(subject)
    @subject = subject
  end

  def pending?
    subject.callers.any? && raised? && !ignored?
  end

  def ignorable?
    true
  end

  def facts
    []
  end

  private

  attr_reader :subject

  def authorization_request
    subject.authorization_request
  end

  def ignored?
    subject.ignored_problem(key)&.covers?(facts)
  end
end
