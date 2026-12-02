# A signed-in device.
class Session < ApplicationRecord
  belongs_to :user

  validates :token_digest, presence: true, uniqueness: true
end
