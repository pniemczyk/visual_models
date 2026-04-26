# frozen_string_literal: true

module Billing
  class Subscription < ApplicationRecord
    self.table_name = 'billing_subscriptions'

    belongs_to :user
    has_many   :invoices, class_name: 'Billing::Invoice', dependent: :destroy

    validates :plan, presence: true
    validates :status, presence: true

    enum :plan,   { free: 'free', starter: 'starter', pro: 'pro', enterprise: 'enterprise' }
    enum :status, { active: 'active', cancelled: 'cancelled', past_due: 'past_due' }
  end
end
