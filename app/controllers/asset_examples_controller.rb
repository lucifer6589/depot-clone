# Practice page for the "Assets" section of the Action View Helpers guide:
# https://guides.rubyonrails.org/action_view_helpers.html#assets
#
# The view calls the asset helpers directly. There is no data to load here.
class AssetExamplesController < ApplicationController
  # Practice page, so no login is needed.
  allow_unauthenticated_access

  def index
  end
end
