# Sign-in now uses JSON Web Tokens (see JsonWebToken), which are not stored
# in the database, so the sessions table is no longer needed.
class DropSessions < ActiveRecord::Migration[8.1]
  def change
    # The block describes the table, so this migration can be rolled back.
    drop_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token_digest, null: false, index: { unique: true }

      t.timestamps
    end
  end
end
