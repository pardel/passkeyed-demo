class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting the features passkeys need.
  allow_browser versions: :modern

  helper_method :current_user, :signed_in?

  private

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = session[:user_id] && User.find_by(id: session[:user_id])
  end

  def signed_in?
    current_user.present?
  end

  def require_authentication
    return if signed_in?

    redirect_to sign_in_path, alert: "Please sign in first."
  end

  def require_admin
    return if current_user&.admin?

    redirect_to root_path, alert: "That area is for admins."
  end

  def sign_in(user)
    reset_session
    session[:user_id] = user.id
    @current_user = user
  end

  def sign_out
    reset_session
    @current_user = nil
  end
end
