# passkeyed-demo

A small Rails 8 app showing passwordless, usernameless passkey sign-in using
the [`passkeyed`](https://github.com/pardel/passkeyed) gem. Companion to a
two-part series:
[*Passkeys from first principles*](https://www.pardel.dev/2026/06/28/passkeys-from-first-principles.html)
and
[*Building passkeys in Ruby on Rails*](https://www.pardel.dev/2026/07/04/passkeys-in-ruby-on-rails.html).

Stack: Rails 8, Hotwire (Turbo + Stimulus), Tailwind CSS, SQLite, importmap.

## What it does

- **Sign up** with an email (no password), then **add a passkey** on the
  dashboard (the registration / attestation ceremony).
- **Sign in** with that passkey, no username typed (the authentication /
  assertion ceremony, using a discoverable credential). The sign-in page also
  enables conditional UI, so the browser offers passkeys through autofill.
- **Manage passkeys**: hold several at once, rename, and remove them — with a
  guard that stops you deleting your only way in. Each passkey shows whether
  it is synced or device-bound, and when it was last used.
- **Admin area** (the first account created becomes the admin): list users and
  **invite people by email**. The demo sends no mail; it shows an invitation
  link to share. Following the link signs the invited person in to set up
  their first passkey — links expire after 7 days and die the moment a
  passkey is registered.

The two ceremonies live in `SessionsController` and `PasskeysController`, both
of which `include Passkeyed::Ceremonies`. The browser side is the gem's
Stimulus controller (`app/javascript/controllers/passkey_controller.js`),
which uses the browser's native `PublicKeyCredential` JSON methods — no
JavaScript dependency. Invitations are stateless signed tokens
(`generates_token_for` on `User`), so there is no invitation table to manage.

## Running it

The [`passkeyed`](https://rubygems.org/gems/passkeyed) gem is pulled from
RubyGems, so this repo runs on its own.

```sh
bundle install
bin/rails db:prepare
bin/dev            # starts Rails + the Tailwind watcher
```

Open http://localhost:3000, create an account (the first one becomes the
admin), and add a passkey. A passkey needs a secure context: `localhost`
works; over a network use HTTPS.

Set your real domain in production:

```ruby
# config/initializers/passkeyed.rb
config.rp_id           = "your-domain.example"
config.allowed_origins = ["https://your-domain.example"]
```

## Tests

```sh
bin/rails test
```

The integration tests drive both ceremonies with webauthn-ruby's
`WebAuthn::FakeClient`, so they run without a browser or a real authenticator:

- `passkey_flow_test.rb` — the sign-up → register → sign-in round trip,
  tampered assertions, malformed input.
- `passkey_management_test.rb` — multiple passkeys, rename, remove, and the
  last-passkey guard.
- `admin_invitation_flow_test.rb` — the full invitation story, admin-only
  access, and token expiry/invalidation.

## Note

This is a teaching demo. It intentionally leaves out account recovery and
other production concerns — see the gem's README for those caveats.
