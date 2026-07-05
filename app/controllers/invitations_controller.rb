class InvitationsController < ApplicationController
  # GET /invitations/:token — accept an invitation. Possession of the link is
  # the authentication (the standard invite pattern), so a valid token signs
  # the user in and sends them to register their first passkey. Tokens expire
  # after 7 days and stop working as soon as a passkey is registered, so a
  # link can't be replayed to take over an established account.
  def show
    user = User.find_by_token_for(:invitation, params[:token])

    if user
      sign_in(user)
      redirect_to dashboard_path, notice: "Welcome! Add a passkey now so you can sign in next time."
    else
      redirect_to root_path, alert: "That invitation link is invalid or has expired."
    end
  end
end
