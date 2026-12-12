# frozen_string_literal: true

require "test_helper"

class ApplicationJobTest < ActiveSupport::TestCase
  test "queues a job only after the transaction commits" do
    loan = add_loan
    Loan.transaction do
      SendLoanReceiptJob.perform_later(loan)

      assert_no_enqueued_jobs
    end

    assert_enqueued_jobs 1
  end

  test "drops a job when the transaction rolls back" do
    Loan.transaction do
      SendLoanReceiptJob.perform_later(add_loan)
      raise ActiveRecord::Rollback
    end

    assert_no_enqueued_jobs
    assert_equal 0, Loan.count
  end

  test "does the same for emails sent with deliver_later, which use a job class of their own" do
    Loan.transaction do
      LoanMailer.receipt(add_loan).deliver_later
      raise ActiveRecord::Rollback
    end

    assert_no_enqueued_jobs
  end

  test "drops a job whose record has been deleted" do
    data = SendLoanReceiptJob.new(add_loan).serialize
    Loan.delete_all

    assert_nothing_raised { ActiveJob::Base.execute(data) }
    assert_no_enqueued_jobs
  end

  test "tries again when the database was in trouble as the job started, then gives up loudly" do
    data = SendLoanReceiptJob.new(add_loan).serialize

    GlobalID::Locator.stub(:locate, ->(*) { raise ActiveRecord::QueryCanceled }) do
      assert_enqueued_jobs(1) { ActiveJob::Base.execute(data) }
      assert_raises(ActiveJob::DeserializationError) { ActiveJob::Base.execute(data.merge("executions" => 4)) }
    end
  end
end
