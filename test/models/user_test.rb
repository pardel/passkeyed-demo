require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "the first account created becomes the admin" do
    Passkeyed::Credential.delete_all
    User.delete_all

    first = User.create!(email: "first@example.test")
    second = User.create!(email: "second@example.test")

    assert first.admin?
    refute second.admin?
  end

  test "an invitation token stops working once a passkey is registered" do
    user = users(:member)
    token = user.generate_token_for(:invitation)

    assert_equal user, User.find_by_token_for(:invitation, token)

    user.passkeyed_credentials.create!(external_id: "cred", public_key: "k", sign_count: 0)

    assert_nil User.find_by_token_for(:invitation, token)
  end
end
