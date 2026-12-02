class CreateFriendships < ActiveRecord::Migration[8.1]
  def change
    # Two rows per friendship, (A, B) and (B, A), so "my friends" is simply
    # WHERE user_id = me.
    create_table :friendships do |t|
      # Indexed by the unique (user_id, friend_id) index below.
      t.references :user, null: false, foreign_key: true, index: false
      t.references :friend, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end

    # The same friendship cannot be stored twice.
    add_index :friendships, [ :user_id, :friend_id ], unique: true

    # Nobody is friends with themselves.
    add_check_constraint :friendships, "user_id <> friend_id", name: "friendships_not_with_self"
  end
end
