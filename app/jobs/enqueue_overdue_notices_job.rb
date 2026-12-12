# frozen_string_literal: true

# Queues one small job per overdue loan. If one email fails, only that one is
# tried again. Loads loans in batches, so memory stays flat as the list grows.
class EnqueueOverdueNoticesJob < ApplicationJob
  def perform
    Loan.overdue.find_in_batches do |loans|
      ActiveJob.perform_all_later(loans.map { |loan| SendOverdueNoticeJob.new(loan) })
    end
  end
end
