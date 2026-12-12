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

  it "drops a job whose record has been deleted" do
    job = SendLoanReceiptJob.new(add_loan)
    data = job.serialize
    Loan.delete_all

    expect { ActiveJob::Base.execute(data) }.not_to raise_error
  end

  it "tries again when the database was in trouble as the job started, then gives up loudly" do
    data = SendLoanReceiptJob.new(add_loan).serialize
    allow(GlobalID::Locator).to receive(:locate).and_raise(ActiveRecord::QueryCanceled)

    expect { ActiveJob::Base.execute(data) }.to change(enqueued_jobs, :size).by(1)
    expect { ActiveJob::Base.execute(data.merge("executions" => 4)) }.to raise_error(ActiveJob::DeserializationError)
  end

  it "drops a job when the transaction rolls back" do
    Loan.transaction do
      SendLoanReceiptJob.perform_later(add_loan)
      raise ActiveRecord::Rollback
    end

    expect(enqueued_jobs).to be_empty
    expect(Loan.count).to eq(0)
  end

  it "does the same for emails sent with deliver_later, which use a job class of their own" do
    Loan.transaction do
      LoanMailer.receipt(add_loan).deliver_later
      raise ActiveRecord::Rollback
    end

    expect(enqueued_jobs).to be_empty
  end
end
