class Comment < ApplicationRecord
  belongs_to :post
  belongs_to :user # the author

  validates :body, presence: true, length: { maximum: 1000 }
end
