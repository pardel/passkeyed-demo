require "test_helper"
require "webauthn/fake_client"

# The user area: holding several passkeys at once, renaming, and removing —
# including the guard that stops a user deleting their only way in.
class PasskeyManagementTest < ActionDispatch::IntegrationTest
  ORIGIN = "https://example.test"

  setup do
    post sign_up_path, params: { user: { email: "keys@example.test" } }
    @user = User.find_by(email: "keys@example.test")
  end

  test "a user can hold several passkeys and remove one" do
    register_passkey(nickname: "Laptop")
    register_passkey(nickname: "Phone")
    assert_equal 2, @user.passkeyed_credentials.count

    delete passkey_path(@user.passkeyed_credentials.find_by(nickname: "Phone"))

    assert_redirected_to dashboard_path
    assert_equal [ "Laptop" ], @user.passkeyed_credentials.pluck(:nickname)
  end

  test "the last passkey cannot be removed" do
    register_passkey(nickname: "Only key")

    delete passkey_path(@user.passkeyed_credentials.sole)

    assert_redirected_to dashboard_path
    assert_match(/only passkey/, flash[:alert])
    assert_equal 1, @user.passkeyed_credentials.count
  end

  test "a passkey can be renamed" do
    register_passkey(nickname: "Laptop")

    patch passkey_path(@user.passkeyed_credentials.sole), params: { nickname: "Work laptop" }

    assert_redirected_to dashboard_path
    assert_equal "Work laptop", @user.passkeyed_credentials.sole.nickname
  end

  private

  # Run a registration ceremony as the signed-in user; each call models a
  # different device (its own FakeClient, so its own credential).
  def register_passkey(nickname:)
    device = WebAuthn::FakeClient.new(ORIGIN)
    post options_passkeys_path
    attestation = device.create(challenge: JSON.parse(response.body)["challenge"], user_verified: true)
    post passkeys_path, params: { credential: attestation, nickname: nickname }, as: :json
    assert_response :success
  end
end
