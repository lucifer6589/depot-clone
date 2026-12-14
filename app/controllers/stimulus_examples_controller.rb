class StimulusExamplesController < ApplicationController
  # Practice page, so no login is needed.
  allow_unauthenticated_access

  # The page shows the real files so the demo and the code cannot drift apart.
  SOURCE_FILES = %w[
    app/javascript/controllers/counter_controller.js
    app/javascript/controllers/toggle_controller.js
    app/javascript/controllers/filter_controller.js
    app/javascript/controllers/lifecycle_controller.js
    app/javascript/controllers/index.js
    app/javascript/controllers/application.js
    app/javascript/application.js
    config/importmap.rb
  ].freeze

  # GET /stimulus_examples
  def index
    @sources = SOURCE_FILES.to_h do |path|
      [ path, File.read(Rails.root.join(path)) ]
    end
  end
end
