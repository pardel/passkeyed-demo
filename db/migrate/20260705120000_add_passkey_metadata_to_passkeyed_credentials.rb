# frozen_string_literal: true

# Brings the credentials table up to the shape passkeyed's install generator
# now produces: authenticator metadata for the management screen, a last-used
# timestamp, and a text public_key (COSE RSA keys overflow varchar(255) on
# MySQL; harmless but correct on SQLite too).
class AddPasskeyMetadataToPasskeyedCredentials < ActiveRecord::Migration[8.1]
  def change
    reversible do |dir|
      dir.up { change_column :passkeyed_credentials, :public_key, :text, null: false }
      dir.down { change_column :passkeyed_credentials, :public_key, :string, null: false }
    end

    add_column :passkeyed_credentials, :last_used_at, :datetime
    add_column :passkeyed_credentials, :backup_eligible, :boolean
    add_column :passkeyed_credentials, :backed_up, :boolean
    add_column :passkeyed_credentials, :transports, :string
    add_column :passkeyed_credentials, :aaguid, :string
  end
end
