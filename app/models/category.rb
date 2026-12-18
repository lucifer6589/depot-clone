class Category < ApplicationRecord
  belongs_to :parent, class_name: "Category", optional: true, inverse_of: :children
  has_many :children, class_name: "Category", foreign_key: :parent_id,
    dependent: :destroy, inverse_of: :parent

    has_many :products

  # This is the key line for nested forms. It lets us create/update/delete
  # child categories while saving the parent category.
  accepts_nested_attributes_for :children, allow_destroy: true, reject_if: :all_blank

  validates :name, presence: true

  # YOUR CODE: uncomment this helper, then call deep_category.top.name.
  def top
    node = self
    node = node.parent while node.parent
    node
  end
end
