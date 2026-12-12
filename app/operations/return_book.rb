# frozen_string_literal: true

# Closes a loan and frees its copy. Safe to call twice, so a double click or a
# retried request cannot free a copy that someone else has borrowed since.
class ReturnBook
  def self.call(loan:)
    loan.with_lock do
      next unless loan.open?

      loan.update!(returned_at: Time.current)
      loan.copy.update!(on_loan: false)
    end
  end
end
