class CreatePasskeyedCredentials < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :webauthn_id, :string
    add_index :users, :webauthn_id, unique: true

    create_table :passkeyed_credentials do |t|
      t.references :user, polymorphic: true, null: false
      t.string :external_id, null: false
      t.string :public_key, null: false
      t.bigint :sign_count, null: false, default: 0
      t.string :nickname

      t.timestamps
    end

    add_index :passkeyed_credentials, :external_id, unique: true
  end
end
