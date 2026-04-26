# frozen_string_literal: true

class Admin < User
  validates :role, presence: true

  enum :role, { moderator: 'moderator', superadmin: 'superadmin' }
end
