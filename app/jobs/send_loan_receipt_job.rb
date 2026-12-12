# frozen_string_literal: true

class SendLoanReceiptJob < ApplicationJob
  def perform(loan)
    LoanMailer.receipt(loan).deliver_now
  end
end
