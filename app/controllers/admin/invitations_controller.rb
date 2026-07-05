module Admin
  class InvitationsController < ApplicationController
    before_action :require_authentication
    before_action :require_admin

    # POST /admin/invitations — create (or re-surface) an invited account. The
    # demo sends no email: the invitation link appears on the users list for
    # the admin to copy and share out-of-band.
    def create
      user = User.find_or_initialize_by(email: params[:email].to_s.strip.downcase)

      if user.persisted? && user.passkeyed_credentials.exists?
        redirect_to admin_users_path, alert: "#{user.email} already has an account with a passkey."
      elsif user.save
        redirect_to admin_users_path, notice: "Invitation ready for #{user.email} — copy the link below."
      else
        redirect_to admin_users_path, alert: user.errors.full_messages.to_sentence
      end
    end
  end
end
