# frozen_string_literal: true

require "test_helper"

class CheckOutBookTest < ActiveSupport::TestCase
  setup do
    @member = add_member
    @book = add_book(copies: 1)
  end

  test "lends a copy for three weeks" do
    result = check_out

    assert_predicate result, :success?
    assert_equal [@member, 21.days.from_now.to_date], [result.loan.member, result.loan.due_on]
    assert_empty @book.copies.available
  end

  test "sends a receipt" do
    result = check_out

    assert_enqueued_jobs 1
    assert_enqueued_with job: SendLoanReceiptJob, args: [result.loan]
  end

  test "says so when every copy is out" do
    add_loan(book: @book, member: add_member("Ben"))
    result = check_out

    assert_not result.success?
    assert_equal :no_copies, result.error
    assert_nil result.loan
  end

  test "says so when the member has too many loans, and returning one makes room" do
    loans = Array.new(3) { |i| add_loan(member: @member, book: add_book("Book #{i}")) }

    assert_equal :loan_limit, check_out.error

    ReturnBook.call(loan: loans.first)

    assert_predicate check_out, :success?
  end

  test "keeps the loan limit when one member sends many requests at once" do
    books = Array.new(8) { |i| add_book("Book #{i}") }
    results = at_once(8) { |i| check_out(book: books[i]) }

    assert_equal({ nil => 3, loan_limit: 5 }, results.map(&:error).tally)
    assert_equal 3, @member.loans.open.count
  end

  test "lends every copy exactly once when many members want the same book" do
    book = add_book(copies: 5)
    members = Array.new(15) { |i| add_member("Member #{i}") }
    results = at_once(15) { |i| check_out(member: members[i], book:) }

    assert_equal({ nil => 5, no_copies: 10 }, results.map(&:error).tally)
    assert_equal 5, Loan.open.distinct.count(:copy_id)
  end

  test "takes another copy at once instead of waiting for one that is being lent" do
    book = add_book(copies: 2)
    being_lent = book.copies.available.first
    result = Copy.transaction do
      being_lent.lock!
      Thread.new { with_lock_timeout { check_out(book:) } }.value
    end

    assert_predicate result, :success?
    assert_not_equal being_lent, result.loan.copy
  end

  test "leaves the database to refuse a second open loan for the same copy" do
    copy = add_loan.copy
    error = assert_raises(ActiveRecord::RecordNotUnique) do
      Loan.create!(member: @member, copy:, due_on: Date.current)
    end

    assert_match(/one_open_loan_per_copy/, error.message)
  end

  private

  def check_out(member: @member, book: @book) = CheckOutBook.call(member:, book:)
end
