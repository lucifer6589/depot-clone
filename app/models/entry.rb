class Entry < ApplicationRecord
  delegated_type :entryable, types: %w[Message Note], dependent: :destroy

  # YOUR CODE: uncomment this line, then run Entry.first.title in the console.
  delegate :title, to: :entryable
end
