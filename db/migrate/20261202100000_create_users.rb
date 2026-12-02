class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      # bcrypt hash of the password; the plain password is never stored.
      t.string :password_digest, null: false

      t.timestamps
    end

    # Emails are saved lower-case (see User), so this makes them unique
    # whatever the case, even if two sign-ups arrive at the same moment.
    add_index :users, :email, unique: true
  end
end
