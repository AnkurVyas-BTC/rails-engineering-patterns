# frozen_string_literal: true

RSpec.describe ApplicationJob do
  it "queues a job only after the transaction commits" do
    loan = add_loan
    Loan.transaction do
      SendLoanReceiptJob.perform_later(loan)
      expect(enqueued_jobs).to be_empty
    end

    expect(enqueued_jobs.size).to eq(1)
  end

  it "drops a job when the transaction rolls back" do
    Loan.transaction do
      SendLoanReceiptJob.perform_later(add_loan)
      raise ActiveRecord::Rollback
    end

    expect(enqueued_jobs).to be_empty
    expect(Loan.count).to eq(0)
  end
end
