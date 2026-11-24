class Category < ApplicationRecord
  belongs_to :parent, class_name: "Category", optional: true, inverse_of: :children
  has_many :children, class_name: "Category", foreign_key: :parent_id,
    dependent: :destroy, inverse_of: :parent

  # YOUR CODE: uncomment this helper, then call deep_category.top.name.
  def top
    node = self
    node = node.parent while node.parent
    node
  end
end
