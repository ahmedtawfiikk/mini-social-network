class Post < ApplicationRecord
  belongs_to :user # the author
  has_many :comments, dependent: :destroy

  validates :body, presence: true, length: { maximum: 5000 }
end
