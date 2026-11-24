class Vehicle < ApplicationRecord
  # Shared behavior: every subclass inherits this method.
  def description
    "#{color} #{self.class.name.downcase} for $#{price}"
  end
end
