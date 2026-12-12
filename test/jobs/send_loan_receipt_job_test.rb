# frozen_string_literal: true

require "test_helper"
require "net/smtp"

class SendLoanReceiptJobTest < ActiveSupport::TestCase
  setup { @loan = add_loan }

  test "emails the member once, however often it runs" do
    3.times { SendLoanReceiptJob.perform_now(@loan) }

    assert_equal 1, emails.size
    assert_equal [[@loan.member.email], "You borrowed The Quiet River"], [emails.first.to, emails.first.subject]
  end

  test "emails the member once when two workers run it at the same time" do
    # A slow mail server, so that the workers really do overlap.
    server = Proofs::JobRunsTwice::SlowMailServer.new
    ActionMailer::Base.register_interceptor(server)
    at_once(5) { SendLoanReceiptJob.perform_now(Loan.find(@loan.id)) }

    assert_equal 1, server.emails.size
  ensure
    ActionMailer::Base.unregister_interceptor(server)
  end

  test "tries again later when the mail server is in trouble" do
    LoanMailer.stub(:receipt, ->(_) { raise Net::OpenTimeout, "trouble" }) do
      assert_enqueued_with(job: SendLoanReceiptJob, args: [@loan]) { SendLoanReceiptJob.perform_now(@loan) }
    end

    SendLoanReceiptJob.perform_now(@loan)

    assert_equal 1, emails.size
  end

  test "a receipt does not stop the overdue notice for the same loan" do
    SendLoanReceiptJob.perform_now(@loan)
    @loan.update!(due_on: 2.days.ago)
    SendOverdueNoticeJob.perform_now(@loan)

    assert_equal ["You borrowed The Quiet River", "The Quiet River is overdue"], emails.map(&:subject)
  end

  private

  def emails = ActionMailer::Base.deliveries
end
