class CreateFriendRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :friend_requests do |t|
      # Both columns point at users. Indexed together with status below.
      t.references :sender, null: false, foreign_key: { to_table: :users }, index: false
      t.references :receiver, null: false, foreign_key: { to_table: :users }, index: false
      # Enum in FriendRequest: pending (0), accepted (1), rejected (2).
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    # Incoming and outgoing pending requests.
    add_index :friend_requests, [ :receiver_id, :status ]
    add_index :friend_requests, [ :sender_id, :status ]

    # At most one pending request per pair, in either direction: LEAST and
    # GREATEST turn (A, B) and (B, A) into the same key. Accepted and
    # rejected rows are not covered, so they can stay as history.
    add_index :friend_requests,
              "LEAST(sender_id, receiver_id), GREATEST(sender_id, receiver_id)",
              unique: true,
              where: "status = 0",
              name: "index_friend_requests_one_pending_per_pair"

    # No request to yourself.
    add_check_constraint :friend_requests, "sender_id <> receiver_id", name: "friend_requests_not_to_self"
  end
end
