# frozen_string_literal: true

module Proofs
  class LoanLimit < Proof
    about title: "Hold a limit when requests arrive together",
          story: "A member may borrow 3 books, and sends 5 requests at the same moment.",
          file: "app/operations/check_out_book.rb"

    class SlowCheckOut < CheckOutBook
      private

      def lend(copy)
        sleep Proof::PAUSE
        super
      end
    end

    private

    def prepare
      @member = add_member
      @books = Array.new(5) { |i| add_book("Book #{i}") }
    end

    def common_way
      AtOnce.run(5) do |i|
        next if @member.loans.open.count >= 3

        copy = @books[i].copies.available.first
        sleep PAUSE
        copy.update!(on_loan: true)
        @member.loans.create!(copy:, due_on: 21.days.from_now)
      end
      count(Loan.open.count, "loan")
    end

    def better_way
      results = AtOnce.run(5) { |i| SlowCheckOut.call(member: Member.find(@member.id), book: @books[i]) }
      "#{count(Loan.open.count, 'loan')}, #{results.count { |result| result.error == :loan_limit }} refused"
    end
  end
end
