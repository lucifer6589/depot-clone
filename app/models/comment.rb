class Comment < ApplicationRecord
  belongs_to :commentable, polymorphic: true

  # YOUR CODE: uncomment this probe, then call it on comments you create.
  def parent_summary
    "#{commentable_type}##{commentable_id} => #{commentable.class.name}"
  end
end
