# frozen_string_literal: true

module Proofs
  # Counts the SQL statements a block sends to the database.
  module QueryCounter
    IGNORED = %w[SCHEMA TRANSACTION].freeze

    def self.count(&)
      total = 0
      counter = lambda do |*, payload|
        total += 1 unless payload[:cached] || IGNORED.include?(payload[:name])
      end
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &)
      total
    end
  end
end
