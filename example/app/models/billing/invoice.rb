# frozen_string_literal: true

module Billing
  class Invoice < ApplicationRecord
    self.table_name = 'billing_invoices'

    belongs_to :subscription, class_name: 'Billing::Subscription'

    validates :amount_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
    validates :issued_on,    presence: true
    validates :status,       presence: true

    enum :status, { pending: 'pending', paid: 'paid', void: 'void' }

    def amount
      amount_cents / 100.0
    end
  end
end
