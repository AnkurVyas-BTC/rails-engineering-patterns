# frozen_string_literal: true

require "test_helper"

class ReturnBookTest < ActiveSupport::TestCase
  setup { @loan = add_loan }

  test "closes the loan and frees the copy" do
    ReturnBook.call(loan: @loan)

    assert_not @loan.reload.open?
    assert_not @loan.copy.reload.on_loan?
  end

  test "does not free a copy that has since been lent to someone else" do
    loaded_before = Loan.find(@loan.id)
    ReturnBook.call(loan: @loan)
    CheckOutBook.call(member: add_member("Ben"), book: @loan.copy.book)
    ReturnBook.call(loan: loaded_before)

    assert_predicate @loan.copy.reload, :on_loan?
  end
end
