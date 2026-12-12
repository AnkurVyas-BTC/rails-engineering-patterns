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
# One gap is left. If the worker dies after the email goes out and before
# sent_at is saved, the next run sends it again. No job can promise exactly
# once across a database and an email server. This one prefers a rare second
# email to a missing one.
#
# Use it when: the job emails, charges or calls another system.
# Skip it when: running twice changes nothing, such as refreshing a cache.
class SendOverdueNoticeJob < ApplicationJob
  KIND = "overdue"

  # Wait longer after each failure, so a struggling mail server can recover.
  retry_on Net::OpenTimeout, Net::ReadTimeout, wait: :polynomially_longer, attempts: 5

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
