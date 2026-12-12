# frozen_string_literal: true

RSpec.describe CheckOutBook do
  let(:member) { add_member }
  let(:book) { add_book(copies: 1) }

  def check_out(member: self.member, book: self.book) = described_class.call(member:, book:)

  it "lends a copy for three weeks" do
    result = check_out

    expect(result).to be_success
    expect(result.loan).to have_attributes(member:, due_on: 21.days.from_now.to_date)
    expect(book.copies.available).to be_empty
  end

  it "sends a receipt" do
    result = nil
    expect { result = check_out }.to have_enqueued_job(SendLoanReceiptJob).once
    expect(result.loan).to be_persisted
  end

  it "says so when every copy is out" do
    add_loan(book:, member: add_member("Ben"))
    result = check_out

    expect(result).not_to be_success
    expect(result).to have_attributes(error: :no_copies, loan: nil)
  end

  it "says so when the member has too many loans, and returning one makes room" do
    loans = Array.new(3) { |i| add_loan(member:, book: add_book("Book #{i}")) }
    expect(check_out.error).to eq(:loan_limit)

    ReturnBook.call(loan: loans.first)
    expect(check_out).to be_success
  end

  it "keeps the loan limit when one member sends many requests at once" do
    books = Array.new(8) { |i| add_book("Book #{i}") }
    results = at_once(8) { |i| check_out(book: books[i]) }

    expect(results.map(&:error).tally).to eq(nil => 3, loan_limit: 5)
    expect(member.loans.open.count).to eq(3)
  end

  it "lends every copy exactly once when many members want the same book" do
    book = add_book(copies: 5)
    members = Array.new(15) { |i| add_member("Member #{i}") }
    results = at_once(15) { |i| check_out(member: members[i], book:) }

    expect(results.map(&:error).tally).to eq(nil => 5, no_copies: 10)
    expect(Loan.open.distinct.count(:copy_id)).to eq(5)
  end

  it "takes another copy at once instead of waiting for one that is being lent" do
    book = add_book(copies: 2)
    being_lent = book.copies.available.first
    result = Copy.transaction do
      being_lent.lock!
      Thread.new { with_lock_timeout { check_out(book:) } }.value
    end

    expect(result.loan.copy).not_to eq(being_lent)
  end

  it "leaves the database to refuse a second open loan for the same copy" do
    loan = add_loan

    expect { Loan.create!(member:, copy: loan.copy, due_on: Date.current) }
      .to raise_error(ActiveRecord::RecordNotUnique, /one_open_loan_per_copy/)
  end
end
