# frozen_string_literal: true

# Safe to run twice, and tries again when the mail server is in trouble.
# SendOverdueNoticeJob works the same way and explains why.
class SendLoanReceiptJob < ApplicationJob
  KIND = "receipt"

  retry_on(*SendOverdueNoticeJob::MAIL_TROUBLE, wait: :polynomially_longer, attempts: ATTEMPTS)

  def perform(loan)
    notice = loan.notices.create_or_find_by!(kind: KIND)
    notice.with_lock do
      next if notice.sent_at

      LoanMailer.receipt(loan).deliver_now
      notice.update!(sent_at: Time.current)
    end
  end
end
