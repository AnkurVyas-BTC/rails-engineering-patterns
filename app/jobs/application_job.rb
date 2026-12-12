# frozen_string_literal: true

# Pattern: never queue a job for something that did not happen.
#
# A job queued inside a transaction can start before the transaction commits,
# and look for a record that is not there yet. If the transaction rolls back,
# the job runs for a record that never existed.
#
# With this setting Rails holds the job until the commit, and drops it on a
# rollback. It has to be switched on: Rails 8.1 queues jobs right away.
# Three traps:
#
# - Emails sent with deliver_later use a job class of their own, so they need
#   the line in config/initializers/mail_after_commit.rb as well.
# - Rails 8.1 ignores config.active_job.enqueue_after_transaction_commit = true.
# - Before Rails 8.1.2, perform_all_later ignored this setting.
#
# The price: saving and queueing are now two steps. If the queue is down, or the
# process dies between them, the data is saved and the job is lost. The caller
# may also see an error, try again, and do the work twice.
#
# Use it when: the queue is outside your database, such as Redis.
# Skip it when: the queue's tables are in the same database as your data. Then
# queue inside the transaction, and both are saved or neither is.
class ApplicationJob < ActiveJob::Base
  ATTEMPTS = 5

  self.enqueue_after_transaction_commit = true

  # If the record was deleted before the job ran, there is nothing left to do.
  # Any other trouble while loading it, such as a slow database, raises the same
  # error. Look at the cause, or those jobs disappear too.
  rescue_from ActiveJob::DeserializationError do |error|
    next if error.cause.is_a?(ActiveRecord::RecordNotFound)
    raise error if executions >= ATTEMPTS

    retry_job(wait: 10.seconds, error:)
  end
end
