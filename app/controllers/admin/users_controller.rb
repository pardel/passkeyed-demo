module Admin
  class UsersController < ApplicationController
    before_action :require_authentication
    before_action :require_admin

    def index
      @users = User.includes(:passkeyed_credentials).order(:created_at)
    end
  end
end
