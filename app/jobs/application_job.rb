# frozen_string_literal: true

# Pattern: never queue a job for something that did not happen.
#
# A job queued inside a transaction can start before the transaction commits,
# and look for a record that is not there yet. If the transaction rolls back,
# the job runs for a record that never existed.
#
# With this setting Rails holds the job until the commit, and drops it on a
# rollback. It has to be switched on: Rails 8.1 queues jobs right away.
# Before Rails 8.1.2, perform_all_later ignored this setting.
#
# Use it when: jobs are about records, which is nearly always.
# Skip it when: the job must run even if the transaction fails, such as one
# that records the failure.
class ApplicationJob < ActiveJob::Base
  self.enqueue_after_transaction_commit = true

  # The record was deleted before the job ran. There is nothing left to do.
  discard_on ActiveJob::DeserializationError
end
