class Author < ApplicationRecord
  # Query Interface guide: books come back newest first.
  # `inverse_of: :writer` is left over from the associations exercise.
  has_many :books, -> { order(year_published: :desc) }, inverse_of: :writer
end
