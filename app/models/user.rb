class User < ApplicationRecord
  include Passkeyed::Model

  validates :email, presence: true, uniqueness: { case_sensitive: false }

  normalizes :email, with: ->(email) { email.strip.downcase }

  # Demo convenience: the very first account created becomes the admin, so a
  # fresh install has someone who can reach the admin area and invite others.
  before_create { self.admin = true if User.none? }

  # Invitation links are stateless signed tokens: nothing to store or clean up.
  # The embedded value is the newest credential id at issue time (nil for an
  # invited, passkey-less account), so every outstanding link dies the moment
  # the first passkey is registered — an invitation is single-use by effect.
  generates_token_for :invitation, expires_in: 7.days do
    passkeyed_credentials.maximum(:id)
  end
end
