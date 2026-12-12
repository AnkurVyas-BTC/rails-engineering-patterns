# frozen_string_literal: true

require "test_helper"

class EnqueueOverdueNoticesJobTest < ActiveSupport::TestCase
  test "queues one job for each overdue loan and no others" do
    late = Array.new(3) { |i| add_loan(member: add_member("M#{i}"), book: add_book("B#{i}"), due_on: 1.day.ago) }
    add_loan(book: add_book("On time"), due_on: Date.current)
    ReturnBook.call(loan: add_loan(book: add_book("Returned"), due_on: 1.day.ago))

    EnqueueOverdueNoticesJob.perform_now

    queued = enqueued_jobs.map { |job| GlobalID::Locator.locate(job["arguments"].first["_aj_globalid"]) }

    assert_equal late, queued.sort_by(&:id)
  end
end
