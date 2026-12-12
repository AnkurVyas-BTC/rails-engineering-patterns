# frozen_string_literal: true

module Proofs
  class JobForNothing < Proof
    about title: "Never queue a job for something that did not happen",
          story: "A loan is saved and its receipt is queued. Then the transaction rolls back.",
          file: "app/jobs/application_job.rb"

    # What you get from Rails 8.1 without the setting in ApplicationJob.
    class CommonJob < ActiveJob::Base # rubocop:disable Rails/ApplicationJob
      def perform(loan); end
    end

    private

    def common_way = "#{count(jobs_queued(CommonJob), 'job')} for a loan that was never saved"
    def better_way = count(jobs_queued(SendLoanReceiptJob), "job")

    def jobs_queued(job)
      queued = 0
      ActiveSupport::Notifications.subscribed(->(*) { queued += 1 }, "enqueue.active_job") do
        Loan.transaction do
          job.perform_later(add_loan)
          raise ActiveRecord::Rollback
        end
      end
      queued
    end
  end
end
