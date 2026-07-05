# frozen_string_literal: true

# Passkeyed configuration. See https://github.com/pardel/passkeyed.
Passkeyed.configure do |config|
  config.rp_name = "Passkeyed Demo"

  if Rails.env.test?
    # Matches WebAuthn::FakeClient in the test suite.
    config.rp_id = "example.test"
    config.allowed_origins = [ "https://example.test" ]
  else
    # Local development. Set rp_id/allowed_origins to your real domain in prod.
    config.allowed_origins = [ "http://localhost:3000" ]
  end

  config.user_verification = "required"
end
