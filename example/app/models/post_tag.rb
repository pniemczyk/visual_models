# frozen_string_literal: true

class PostTag < ApplicationRecord
  belongs_to :post
  belongs_to :tag

  validates :post, :tag, presence: true
  validates :tag_id, uniqueness: { scope: :post_id }
end
