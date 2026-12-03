class User < ApplicationRecord
  # Adds password / password confirmation, stores a bcrypt hash in
  # password_digest, and gives us User.authenticate_by(email:, password:).
  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :comments, dependent: :destroy

  has_many :sent_friend_requests, class_name: "FriendRequest", foreign_key: :sender_id,
                                  inverse_of: :sender, dependent: :destroy
  has_many :received_friend_requests, class_name: "FriendRequest", foreign_key: :receiver_id,
                                      inverse_of: :receiver, dependent: :destroy

  # A friendship has two rows: the one this user owns, and the mirror row
  # where this user is the friend. Both go if the user is deleted.
  has_many :friendships, dependent: :destroy
  has_many :inverse_friendships, class_name: "Friendship", foreign_key: :friend_id,
                                 inverse_of: :friend, dependent: :destroy
  has_many :friends, through: :friendships

  # " Sara@Example.com " and "sara@example.com" are the same email.
  normalizes :name, with: ->(name) { name.strip }
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email, presence: true,
                    length: { maximum: 255 },
                    format: { with: URI::MailTo::EMAIL_REGEXP },
                    uniqueness: true
  # has_secure_password already requires a password on create and limits it
  # to 72 bytes (bcrypt's maximum). allow_nil lets other updates skip it.
  validates :password, length: { minimum: 8 }, allow_nil: true

  # True when the two users are friends (there is a friendship row).
  def friends_with?(other_user)
    friendships.exists?(friend_id: other_user.id)
  end
end
