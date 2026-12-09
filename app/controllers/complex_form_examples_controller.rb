# Practice controller for section 9 of the Action View Form Helpers guide:
# "Building Complex Forms"
# https://guides.rubyonrails.org/form_helpers.html#building-complex-forms
#
# Parent:  Category
# Children: Category (self-referential through parent_id)
#
# We track the IDs we create in the session so this page does not list or
# modify the categories from the earlier associations exercise.
class ComplexFormExamplesController < ApplicationController
  allow_unauthenticated_access

  before_action :set_category, only: %i[ edit update ]

  # GET /complex_form_examples
  def index
    @category = Category.new

    # If an association has no children, fields_for renders nothing. Build a
    # few empty children so the form has fields to show on the first visit.
    3.times { @category.children.build }

    @categories = practice_categories
  end

  # POST /categories
  def create
    @category = Category.new(category_params)

    if @category.save
      remember_category(@category)
      redirect_to edit_category_path(@category),
        notice: "Created category ##{@category.id} with #{@category.children.count} child categories."
    else
      @categories = practice_categories
      render :index, status: :unprocessable_content
    end
  end

  # GET /categories/:id/edit
  def edit
    # Add two blank child rows so you can add more children while editing.
    2.times { @category.children.build }
  end

  # PATCH/PUT /categories/:id
  def update
    if @category.update(category_params)
      remember_category(@category)
      redirect_to edit_category_path(@category),
        notice: "Updated category ##{@category.id}. Its children were saved in the same request."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private
    def set_category
      @category = Category.find(params.expect(:id))
    end

    def category_params
      # children_attributes uses a double array in params.expect. This permits
      # the nested child hashes, including id and _destroy for saved children.
      params.expect(category: [
        :name,
        children_attributes: [[ :id, :name, :_destroy ]]
      ])
    end

    def remember_category(category)
      ids = Array(session[:complex_form_category_ids])
      session[:complex_form_category_ids] = (ids + [ category.id ]).uniq
    end

    def practice_categories
      Category.where(id: Array(session[:complex_form_category_ids])).order(:id)
    end
end
