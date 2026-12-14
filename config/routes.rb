Rails.application.routes.draw do
  resources :testing2s
  get "admin/index"
  get "admin" => "admin#index"
  resources :users
  resource :session
  resources :passwords, param: :token
  resources :products
  resources :books, only: %i[ index show ]
  resources :support_requests, only: %i[index update]

  # Practice pages for the "Using render" section of the
  # "Layouts and Rendering in Rails" guide. Each URL maps to one small
  # example action in RenderExamplesController.
  get "render_examples", to: "render_examples#index", as: :render_examples
  get "render_examples/automatic_render", to: "render_examples#automatic_render"
  get "render_examples/render_other_template", to: "render_examples#render_other_template"
  get "render_examples/render_other_controller", to: "render_examples#render_other_controller"
  get "render_examples/plain", to: "render_examples#plain"
  get "render_examples/html", to: "render_examples#html"
  get "render_examples/json", to: "render_examples#json"
  get "render_examples/status", to: "render_examples#status"
  get "render_examples/no_layout", to: "render_examples#no_layout"
  get "render_examples/redirect_example", to: "render_examples#redirect_example"

  # Practice page for the "Assets" section of the Action View Helpers guide.
  get "asset_examples", to: "asset_examples#index", as: :asset_examples

  # Practice page for the "Creating Forms with Model Objects" section of the
  # Form Helpers guide. The page lives at /form_examples, but form_with uses
  # the Car model name to submit to /cars.
  get "form_examples", to: "form_examples#index", as: :form_examples
  resources :cars, controller: "form_examples", only: %i[ create edit update destroy ]

  # Practice page for the "Form Input Naming Conventions and params Hash"
  # section of the Form Helpers guide.
  get "param_examples", to: "param_examples#index", as: :param_examples
  post "param_examples", to: "param_examples#submit"

  # Practice page for the "Building Complex Forms" section of the Form Helpers
  # guide. The page lives at /complex_form_examples, and the nested form uses
  # Category routes.
  get "complex_form_examples", to: "complex_form_examples#index", as: :complex_form_examples
  resources :categories, controller: "complex_form_examples", only: %i[ create edit update ]

  # Practice pages for seeing Turbo Drive navigation and form submissions.
  get "turbo_examples", to: "turbo_examples#index", as: :turbo_examples
  get "turbo_examples/second", to: "turbo_examples#second", as: :turbo_examples_second
  post "turbo_examples", to: "turbo_examples#create"

  # Practice pages for comparing a whole-page link (no frame) with a link
  # inside turbo_frame_tag (only the frame updates).
  get "turbo_frame_examples", to: "turbo_frame_examples#index", as: :turbo_frame_examples
  get "turbo_frame_examples/plain", to: "turbo_frame_examples#plain", as: :turbo_frame_examples_plain
  get "turbo_frame_examples/frame", to: "turbo_frame_examples#frame", as: :turbo_frame_examples_frame

  # Practice pages for Turbo Streams. A normal Turbo form gets a
  # text/vnd.turbo-stream.html response; an opt-out form gets a full page.
  get "turbo_stream_examples", to: "turbo_stream_examples#index", as: :turbo_stream_examples
  post "turbo_stream_examples", to: "turbo_stream_examples#create"
  delete "turbo_stream_examples", to: "turbo_stream_examples#reset", as: :reset_turbo_stream_examples
  delete "turbo_stream_examples/:id", to: "turbo_stream_examples#destroy", as: :turbo_stream_example

  # Practice page for Stimulus controllers, targets, actions, values, classes,
  # and lifecycle callbacks.
  get "stimulus_examples", to: "stimulus_examples#index", as: :stimulus_examples

  scope "(:locale)" do
    resources :orders
    resources :line_items
    resources :carts
    root "store#index", as: "store_index", via: :all
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
