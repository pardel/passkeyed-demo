class RegistrationsController < ApplicationController
  def new
    redirect_to dashboard_path and return if signed_in?

    @user = User.new
  end

  def create
    @user = User.find_or_initialize_by(email: registration_email)

    # A finished account (has at least one passkey) should sign in, not re-register.
    if @user.persisted? && @user.passkeyed_credentials.exists?
      redirect_to sign_in_path, alert: "That email already has an account. Sign in with your passkey."
      return
    end

    # New email, or an abandoned passkey-less account being re-claimed.
    if @user.save
      sign_in(@user)
      redirect_to dashboard_path,
                  notice: "Account ready. Add a passkey now so you can sign in next time."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def registration_email
    params.dig(:user, :email).to_s.strip.downcase
  end
end
