# frozen_string_literal: true

require "net/smtp"

# Pattern: a job that is safe to run twice.
#
# Every queue can run a job more than once: a worker dies before it reports
# back, a deploy restarts it, or someone presses retry. So the job has to know
# whether its work is already done.
#
# One row per loan and kind of notice is that memory. The unique index means
# two workers end up with the same row, and the lock makes the second one wait,
# see sent_at, and stop.
#
# One gap is left: the email goes out, but this job never learns that it did.
# The worker dies before sent_at is saved, or the mail server accepts the email
# and its answer is lost or comes too late. The next run sends it again. A
# server that is always too late gets the email on every attempt, so up to 5
# times. No job can promise exactly once across a database and an email server.
# This one prefers an extra email to a missing one.
#
# The price: the lock and a database connection are held while the email goes
# out, so give your mail server a short timeout, but longer than it normally
# takes to answer. If that is too long to hold them, save sent_at first and then
# send. A crash then means a missing email.
#
# Use it when: the job emails, charges or calls another system.
# Skip it when: running twice changes nothing, such as refreshing a cache.
class SendOverdueNoticeJob < ApplicationJob
  KIND = "overdue"

  # The mail server is busy, slow, restarting or out of reach. Trying again can
  # help with these. It cannot help with a wrong address or password.
  MAIL_TROUBLE = [
    Net::OpenTimeout, Net::ReadTimeout, Net::SMTPServerBusy, SystemCallError, EOFError, SocketError
  ].freeze

  # Wait longer after each failure, so a struggling mail server can recover.
  retry_on(*MAIL_TROUBLE, wait: :polynomially_longer, attempts: ATTEMPTS)

  def perform(loan)
    return unless loan.overdue?

    notice = loan.notices.create_or_find_by!(kind: KIND)
    notice.with_lock do
      next if notice.sent_at

      LoanMailer.overdue(loan).deliver_now
      notice.update!(sent_at: Time.current)
    end
  end
end
