require "test_helper"
require "webauthn/fake_client"

# End-to-end exercise of the passwordless flow, driven by webauthn-ruby's
# FakeClient so no real browser or authenticator is needed. user_verified: true
# models a platform authenticator (Touch ID / Windows Hello) doing a UV gesture,
# which the app requires.
class PasskeyFlowTest < ActionDispatch::IntegrationTest
  ORIGIN = "https://example.test"

  test "sign up, add a passkey, sign out, then sign in passwordlessly" do
    device = WebAuthn::FakeClient.new(ORIGIN)

    post sign_up_path, params: { user: { email: "alice@example.test" } }
    assert_redirected_to dashboard_path
    user = User.find_by(email: "alice@example.test")
    assert user, "expected the account to be created"

    # Registration ceremony (attestation).
    post options_passkeys_path
    assert_response :success
    attestation = device.create(challenge: JSON.parse(response.body)["challenge"], user_verified: true)

    post passkeys_path, params: { credential: attestation, nickname: "Laptop" }, as: :json
    assert_response :success
    assert_equal 1, user.passkeyed_credentials.count
    assert_equal "Laptop", user.passkeyed_credentials.first.nickname

    # Sign out, and confirm the dashboard is now protected.
    delete sign_out_path
    assert_redirected_to root_path
    get dashboard_path
    assert_redirected_to sign_in_path

    # Authentication ceremony (assertion) — no email typed.
    post session_options_path
    assert_response :success
    assertion = device.get(challenge: JSON.parse(response.body)["challenge"], user_verified: true)

    post session_path, params: { credential: assertion }, as: :json
    assert_response :success

    # Signed back in.
    get dashboard_path
    assert_response :success
    assert_match "Laptop", response.body
  end

  test "an assertion without user verification is rejected" do
    device = WebAuthn::FakeClient.new(ORIGIN)

    post sign_up_path, params: { user: { email: "uv@example.test" } }
    post options_passkeys_path
    attestation = device.create(challenge: JSON.parse(response.body)["challenge"], user_verified: true)
    post passkeys_path, params: { credential: attestation }, as: :json
    delete sign_out_path

    post session_options_path
    # user_verified: false — the app requires UV, so this must fail.
    assertion = device.get(challenge: JSON.parse(response.body)["challenge"], user_verified: false)
    post session_path, params: { credential: assertion }, as: :json
    assert_response :unauthorized
  end

  test "a tampered assertion is rejected" do
    device = WebAuthn::FakeClient.new(ORIGIN)

    post sign_up_path, params: { user: { email: "mallory@example.test" } }
    post options_passkeys_path
    attestation = device.create(challenge: JSON.parse(response.body)["challenge"], user_verified: true)
    post passkeys_path, params: { credential: attestation }, as: :json
    delete sign_out_path

    post session_options_path
    assertion = device.get(challenge: WebAuthn.generate_user_id, user_verified: true)
    post session_path, params: { credential: assertion }, as: :json
    assert_response :unauthorized
    get dashboard_path
    assert_redirected_to sign_in_path
  end

  test "malformed credential input is rejected cleanly, not a 500" do
    post sign_up_path, params: { user: { email: "junk@example.test" } }
    post options_passkeys_path
    post passkeys_path, params: { credential: { junk: 1 } }, as: :json
    assert_response :unprocessable_entity
  end

  test "an abandoned passkey-less email can be re-claimed" do
    post sign_up_path, params: { user: { email: "reclaim@example.test" } }
    assert_redirected_to dashboard_path
    delete sign_out_path

    # Same email, no passkey was ever added: re-registration must succeed.
    post sign_up_path, params: { user: { email: "reclaim@example.test" } }
    assert_redirected_to dashboard_path
    assert_equal 1, User.where(email: "reclaim@example.test").count
  end

  # Passkey add/rename/remove (including the last-passkey guard) is covered in
  # test/integration/passkey_management_test.rb.
end
