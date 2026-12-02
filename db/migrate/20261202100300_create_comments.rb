class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments do |t|
      # Indexed by (post_id, created_at) below.
      t.references :post, null: false, foreign_key: true, index: false
      # The author.
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false

      t.timestamps
    end

    # The comments of a post, in the order they were written.
    add_index :comments, [ :post_id, :created_at ]
  end
end
