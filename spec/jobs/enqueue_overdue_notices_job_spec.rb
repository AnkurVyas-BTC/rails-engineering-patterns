# frozen_string_literal: true

RSpec.describe EnqueueOverdueNoticesJob do
  it "queues one job for each overdue loan and no others" do
    late = Array.new(3) { |i| add_loan(member: add_member("M#{i}"), book: add_book("B#{i}"), due_on: 1.day.ago) }
    add_loan(book: add_book("On time"), due_on: Date.current)
    ReturnBook.call(loan: add_loan(book: add_book("Returned"), due_on: 1.day.ago))

    described_class.perform_now

    queued = enqueued_jobs.map { |job| GlobalID::Locator.locate(job["arguments"].first["_aj_globalid"]) }
    expect(queued).to match_array(late)
  end
end
