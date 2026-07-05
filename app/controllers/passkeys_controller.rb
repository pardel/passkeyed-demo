class PasskeysController < ApplicationController
  include Passkeyed::Ceremonies

  before_action :require_authentication

  # POST /passkeys/options — issue a registration challenge.
  def options
    render json: passkey_registration_options(current_user)
  end

  # POST /passkeys — verify the attestation and store the credential.
  def create
    passkey_register!(current_user, params[:credential], nickname: params[:nickname])
    render json: { status: "ok" }
  rescue Passkeyed::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # PATCH /passkeys/:id — rename a passkey. rename_passkey is scoped through
  # the owner, so a foreign id 404s instead of touching another account's key.
  def update
    current_user.rename_passkey(params[:id], params[:nickname])
    redirect_to dashboard_path, notice: "Passkey renamed."
  end

  # DELETE /passkeys/:id — remove a passkey. Removing the last one would lock
  # the account out (passwordless means no fallback), so require another first.
  def destroy
    if current_user.passkeyed_credentials.one?
      redirect_to dashboard_path,
                  alert: "That's your only passkey — add another one before removing it."
      return
    end

    current_user.revoke_passkey(params[:id])
    redirect_to dashboard_path, notice: "Passkey removed."
  end
end
