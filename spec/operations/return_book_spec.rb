# frozen_string_literal: true

RSpec.describe ReturnBook do
  it "closes the loan and frees the copy" do
    loan = add_loan
    described_class.call(loan:)

    expect(loan.reload).not_to be_open
    expect(loan.copy.reload).not_to be_on_loan
  end

  it "does not free a copy that has since been lent to someone else" do
    loan = add_loan
    loaded_before = Loan.find(loan.id)
    described_class.call(loan:)
    CheckOutBook.call(member: add_member("Ben"), book: loan.copy.book)
    described_class.call(loan: loaded_before)

    expect(loan.copy.reload).to be_on_loan
  end
end
