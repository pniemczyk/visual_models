# frozen_string_literal: true

class Image < ApplicationRecord
  belongs_to :imageable, polymorphic: true

  validates :url, presence: true
  validates :alt, presence: true
end
