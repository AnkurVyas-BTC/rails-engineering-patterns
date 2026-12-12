# frozen_string_literal: true

require "test_helper"
require "net/smtp"

class SendOverdueNoticeJobTest < ActiveSupport::TestCase
  setup { @loan = add_loan(due_on: 2.days.ago) }

  test "emails the member once, however often it runs" do
    3.times { SendOverdueNoticeJob.perform_now(@loan) }

    assert_equal 1, emails.size
    assert_equal [[@loan.member.email], "The Quiet River is overdue"], [emails.first.to, emails.first.subject]
  end

  test "emails the member once when two workers run it at the same time" do
    at_once(5) { SendOverdueNoticeJob.perform_now(@loan) }

    assert_equal 1, emails.size
  end

  test "does nothing once the book is back" do
    ReturnBook.call(loan: @loan)
    SendOverdueNoticeJob.perform_now(@loan.reload)

    assert_empty emails
  end

  [Net::OpenTimeout, Net::ReadTimeout, Net::SMTPServerBusy, Errno::ECONNREFUSED, Errno::ECONNRESET, EOFError,
   SocketError].each do |trouble|
    test "tries again later after #{trouble}" do
      LoanMailer.stub(:overdue, ->(_) { raise trouble, "trouble" }) do
        assert_enqueued_with(job: SendOverdueNoticeJob, args: [@loan]) { SendOverdueNoticeJob.perform_now(@loan) }
      end

      assert_empty @loan.notices.where.not(sent_at: nil)

      SendOverdueNoticeJob.perform_now(@loan)

      assert_equal 1, emails.size
    end
  end

  private

  def emails = ActionMailer::Base.deliveries
end
