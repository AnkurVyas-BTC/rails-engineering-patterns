# frozen_string_literal: true

module Proofs
  class JobRunsTwice < Proof
    about title: "Run the same job twice safely",
          story: "A queue hands one overdue notice to two workers at the same moment.",
          file: "app/jobs/send_overdue_notice_job.rb"

    # Checks first, but two workers can both check before either one records.
    class CommonJob < ApplicationJob
      def perform(loan)
        return if loan.notices.exists?(kind: "overdue")

        LoanMailer.overdue(loan).deliver_now
        loan.notices.create!(kind: "overdue", sent_at: Time.current)
      end
    end

    # Stands in for a mail server that takes a moment to answer.
    class SlowMailServer
      attr_reader :emails

      def initialize = @emails = Queue.new

      def delivering_email(mail)
        emails << mail
        sleep Proof::PAUSE
      end
    end

    private

    def prepare
      @loan = add_loan(due_on: 2.days.ago)
    end

    def common_way = emails_sent_by(CommonJob)
    def better_way = emails_sent_by(SendOverdueNoticeJob)

    def emails_sent_by(job)
      server = SlowMailServer.new
      ActionMailer::Base.register_interceptor(server)
      AtOnce.run(2, expect: ActiveRecord::RecordNotUnique) { job.perform_now(Loan.find(@loan.id)) }
      count(server.emails.size, "email")
    ensure
      ActionMailer::Base.unregister_interceptor(server)
    end
  end
end
