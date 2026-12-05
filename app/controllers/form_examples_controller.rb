# Practice controller for the "Creating Forms with Model Objects" section of
# the Action View Form Helpers guide:
# https://guides.rubyonrails.org/form_helpers.html#creating-forms-with-model-objects
#
# We use the existing Car model because it has simple fields (color and price)
# and no required associations. The routes are named `cars`, but they point to
# this controller so the practice code stays separate from the rest of the app.
class FormExamplesController < ApplicationController
  # These are practice pages, so no login is needed.
  allow_unauthenticated_access

  before_action :set_car, only: %i[ edit update destroy ]

  # GET /form_examples
  #
  # This page shows a form for a NEW Car. The same page also lists existing
  # cars so you can click Edit and compare the new-record form with the
  # existing-record form.
  def index
    @car = Car.new
    @cars = Car.order(:id)
  end

  # POST /cars
  #
  # `form_with model: @car` sends the fields as params[:car], so we only allow
  # those keys through. This is the same strong-params pattern used elsewhere
  # in the app.
  def create
    @car = Car.new(car_params)

    if @car.save
      redirect_to form_examples_path,
        notice: "Created Car ##{@car.id}. The form sent params[:car] = #{car_params.to_h.inspect}"
    else
      @cars = Car.order(:id)
      render :index, status: :unprocessable_content
    end
  end

  # GET /cars/:id/edit
  #
  # `@car` is a persisted record now. When the form partial calls
  # `form_with model: @car`, Rails uses the record to choose:
  #   - the URL:   /cars/:id
  #   - the verb:  PATCH (through a hidden _method field)
  #   - the text:  "Update Car"
  def edit
  end

  # PATCH/PUT /cars/:id
  def update
    if @car.update(car_params)
      redirect_to form_examples_path,
        notice: "Updated Car ##{@car.id}. The form sent PATCH, not POST. params[:car] = #{car_params.to_h.inspect}"
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /cars/:id
  def destroy
    @car.destroy!
    redirect_to form_examples_path, notice: "Deleted Car ##{@car.id}."
  end

  private
    def set_car
      @car = Car.find(params.expect(:id))
    end

    def car_params
      # The form only has these two inputs. Rails puts them under the "car"
      # key because the form is bound to a Car model object.
      params.expect(car: [ :color, :price ])
    end
end
