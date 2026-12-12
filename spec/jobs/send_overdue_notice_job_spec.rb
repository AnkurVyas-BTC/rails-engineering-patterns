# frozen_string_literal: true

RSpec.describe SendOverdueNoticeJob do
  let(:loan) { add_loan(due_on: 2.days.ago) }

  def emails = ActionMailer::Base.deliveries

  it "emails the member once, however often it runs" do
    3.times { described_class.perform_now(loan) }

    expect(emails.size).to eq(1)
    expect(emails.first).to have_attributes(to: [loan.member.email], subject: "The Quiet River is overdue")
  end

  it "emails the member once when two workers run it at the same time" do
    loan
    at_once(5) { described_class.perform_now(loan) }

    expect(emails.size).to eq(1)
  end

  it "does nothing once the book is back" do
    ReturnBook.call(loan:)
    described_class.perform_now(loan.reload)

    expect(emails).to be_empty
  end

  it "tries again later when the email could not be sent" do
    allow(LoanMailer).to receive(:overdue).and_raise(Net::OpenTimeout)
    expect { described_class.perform_now(loan) }.to have_enqueued_job(described_class).with(loan)
    expect(loan.notices.where.not(sent_at: nil)).to be_empty

    allow(LoanMailer).to receive(:overdue).and_call_original
    described_class.perform_now(loan)
    expect(emails.size).to eq(1)
  end
end
