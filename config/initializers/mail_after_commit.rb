# frozen_string_literal: true

# deliver_later does not use ApplicationJob, so its setting does not cover mail.
# See app/jobs/application_job.rb.
ActiveSupport.on_load(:action_mailer) do
  ActionMailer::MailDeliveryJob.enqueue_after_transaction_commit = true
end
