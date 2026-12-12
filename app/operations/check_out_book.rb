# frozen_string_literal: true

# Pattern: hold a limit, and share out a scarce thing, when requests arrive at
# the same moment.
#
# Checking first and writing second works in development and fails in
# production, because two requests can both check before either one writes.
# Two locks close that gap:
#
# 1. Locking the member means one member's requests run one at a time, so the
#    loan count cannot change between the check and the new loan.
# 2. FOR UPDATE SKIP LOCKED gives each request a different free copy. Nobody
#    waits for a copy that someone else is already taking. The price: if that
#    other request then fails, this one has already been told there is no copy.
#
# on_loan lives on the copy, the row being locked, on purpose. When Postgres
# gets the lock it checks the row again, so it sees that a copy has just gone.
# It would not notice a new row in loans.
#
# This needs READ COMMITTED, the default in Postgres. Called inside a REPEATABLE
# READ transaction, the count reads old data, and the limit fails silently.
#
# The receipt is queued after the commit because of the setting in
# ApplicationJob. Without it, the job could start before the loan is saved.
#
# Use it when: a rule spans several rows, or several people want the last one.
# Skip it when: a unique index can express the whole rule. That is simpler.
class CheckOutBook
  LOAN_LIMIT = 3
  LOAN_PERIOD = 21.days

  Result = Data.define(:loan, :error) do
    def success? = error.nil?
  end

  def self.call(...) = new(...).call

  def initialize(member:, book:)
    @member = member
    @book = book
  end

  def call
    @member.with_lock do
      next refuse(:loan_limit) if @member.loans.open.count >= LOAN_LIMIT

      copy = free_copy
      next refuse(:no_copies) unless copy

      lend(copy)
    end
  end

  private

  def free_copy
    @book.copies.available.lock("FOR UPDATE SKIP LOCKED").first
  end

  def lend(copy)
    copy.update!(on_loan: true)
    loan = @member.loans.create!(copy:, due_on: LOAN_PERIOD.from_now)
    SendLoanReceiptJob.perform_later(loan)
    Result.new(loan:, error: nil)
  end

  def refuse(reason) = Result.new(loan: nil, error: reason)
end
