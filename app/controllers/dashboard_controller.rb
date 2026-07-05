class DashboardController < ApplicationController
  before_action :require_authentication

  def show
    @passkeys = current_user.passkeyed_credentials.order(created_at: :desc)
  end
end
