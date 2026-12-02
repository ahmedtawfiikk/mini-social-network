class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts do |t|
      # The author. Indexed by (user_id, created_at) below.
      t.references :user, null: false, foreign_key: true, index: false
      t.text :body, null: false

      t.timestamps
    end

    # For the feed and for the posts of one user, both sorted by date.
    add_index :posts, [ :user_id, :created_at ]
  end
end
