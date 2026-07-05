class SessionsController < ApplicationController
  include Passkeyed::Ceremonies

  def new
    redirect_to dashboard_path if signed_in?
  end

  # POST /sign_in/options — issue an authentication challenge.
  def options
    render json: passkey_authentication_options
  end

  # POST /sign_in — verify the assertion and start a session.
  def create
    user = passkey_authenticate!(params[:credential])
    sign_in(user)
    render json: { status: "ok" }
  rescue Passkeyed::Error
    render json: { error: "We could not verify that passkey." }, status: :unauthorized
  end

  def destroy
    sign_out
    redirect_to root_path, notice: "Signed out."
  end
end
