# frozen_string_literal: true

module Proofs
  class LastCopies < Proof
    about title: "Share out the last copies",
          story: "10 members ask for the same book at the same moment. The library has 3 copies.",
          file: "app/operations/check_out_book.rb"

    private

    def prepare
      @members = Array.new(10) { |i| add_member("Member #{i}") }
      @book = add_book(copies: 3)
    end

    # Everyone is shown the same first free copy. The unique index stops it
    # being lent twice, so nine people get an error instead of another copy.
    def common_way
      results = AtOnce.run(10, expect: ActiveRecord::RecordNotUnique) do |i|
        copy = @book.copies.available.first
        sleep PAUSE
        Loan.transaction do
          copy.update!(on_loan: true)
          @members[i].loans.create!(copy:, due_on: 21.days.from_now)
        end
      end
      errors = results.grep(ActiveRecord::RecordNotUnique).size
      "#{count(Loan.open.count, 'loan')}, #{count(errors, 'error')}, " \
        "#{count(@book.copies.available.count, 'copy')} left on the shelf"
    end

    def better_way
      results = AtOnce.run(10) { |i| LoanLimit::SlowCheckOut.call(member: @members[i], book: @book) }
      "#{count(Loan.open.count, 'loan')}, #{results.count { |result| result.error == :no_copies }} refused"
    end
  end
end
