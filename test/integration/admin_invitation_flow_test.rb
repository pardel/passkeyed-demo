require "test_helper"
require "webauthn/fake_client"

# The invite-a-user story: an admin creates an invitation, the invited person
# follows the link, registers their first passkey, and from then on signs in
# with it — while the used link goes dead.
class AdminInvitationFlowTest < ActionDispatch::IntegrationTest
  ORIGIN = "https://example.test"

  test "admin invites a user who sets up a passkey via the invitation link" do
    sign_in_via_invitation(users(:admin))

    post admin_invitations_path, params: { email: "Carol@Example.test " }
    assert_redirected_to admin_users_path
    carol = User.find_by(email: "carol@example.test")
    assert carol, "expected the invited account to be created (email normalized)"
    refute carol.admin?

    # The users list shows the invited account and its link.
    get admin_users_path
    assert_response :success
    assert_match "carol@example.test", response.body
    assert_match "Invitation link", response.body

    token = carol.generate_token_for(:invitation)
    delete sign_out_path

    # Carol follows the link: signed in and prompted to add a passkey.
    get invitation_path(token)
    assert_redirected_to dashboard_path
    follow_redirect!
    assert_match(/Add a passkey/, response.body)

    # She registers a passkey through the normal ceremony.
    device = WebAuthn::FakeClient.new(ORIGIN)
    post options_passkeys_path
    attestation = device.create(challenge: JSON.parse(response.body)["challenge"], user_verified: true)
    post passkeys_path, params: { credential: attestation, nickname: "Carol's laptop" }, as: :json
    assert_response :success

    # The invitation link is now dead — it cannot re-enter the account.
    delete sign_out_path
    get invitation_path(token)
    assert_redirected_to root_path

    # But the passkey signs her in.
    post session_options_path
    assertion = device.get(challenge: JSON.parse(response.body)["challenge"], user_verified: true)
    post session_path, params: { credential: assertion }, as: :json
    assert_response :success
  end

  test "the admin area is closed to non-admins" do
    sign_in_via_invitation(users(:member))

    get admin_users_path
    assert_redirected_to root_path

    post admin_invitations_path, params: { email: "x@example.test" }
    assert_redirected_to root_path
    assert_nil User.find_by(email: "x@example.test")
  end

  test "the admin area requires sign-in" do
    get admin_users_path
    assert_redirected_to sign_in_path
  end

  test "a garbled invitation token is rejected" do
    get invitation_path("not-a-real-token")

    assert_redirected_to root_path
    assert_match(/invalid or has expired/, flash[:alert])
  end

  test "an invitation expires after 7 days" do
    token = users(:member).generate_token_for(:invitation)

    travel 8.days do
      get invitation_path(token)
      assert_redirected_to root_path
    end
  end

  test "inviting an address that already has a passkey does not reissue a link" do
    # Establish dana: sign up and register a passkey.
    device = WebAuthn::FakeClient.new(ORIGIN)
    post sign_up_path, params: { user: { email: "dana@example.test" } }
    post options_passkeys_path
    attestation = device.create(challenge: JSON.parse(response.body)["challenge"], user_verified: true)
    post passkeys_path, params: { credential: attestation }, as: :json
    delete sign_out_path

    # An invitation for an established account must not open a way in past
    # the passkey.
    sign_in_via_invitation(users(:admin))
    post admin_invitations_path, params: { email: "dana@example.test" }

    assert_redirected_to admin_users_path
    assert_match(/already has an account/, flash[:alert])
  end

  private

  # Fixture users own no passkeys (private keys live on real devices), so an
  # admin session in tests starts the same way an invited user's would: by
  # following an invitation link.
  def sign_in_via_invitation(user)
    get invitation_path(user.generate_token_for(:invitation))
    assert_redirected_to dashboard_path
  end
end
