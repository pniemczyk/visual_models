# frozen_string_literal: true

class Post < ApplicationRecord
  belongs_to :user
  has_many   :comments,  dependent: :destroy
  has_many   :post_tags, dependent: :destroy
  has_many   :tags,      through: :post_tags
  has_many   :images,    as: :imageable, dependent: :destroy

  validates :title, presence: true
  validates :body,  presence: true

  enum :status, { draft: 'draft', published: 'published', archived: 'archived' }

  scope :published, -> { where(status: :published) }
end
