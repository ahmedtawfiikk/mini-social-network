class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    # One row per signed-in device. Signing out deletes the row.
    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      # SHA-256 digest of the token; the raw token is never stored.
      t.string :token_digest, null: false

      t.timestamps
    end

    add_index :sessions, :token_digest, unique: true
  end
end
