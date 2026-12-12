# frozen_string_literal: true

RSpec.describe OverdueReport do
  def add_late_loans(count)
    Array.new(count) do |i|
      add_loan(member: add_member("Member #{i}"), book: add_book("Book #{i}", author: "Author #{i}"),
               due_on: 3.days.ago)
    end
  end

  it "lists who has what, longest overdue first" do
    add_loan(member: add_member("Ana"), book: add_book("The Quiet River"), due_on: 2.days.ago)
    add_loan(member: add_member("Ben"), book: add_book("Salt Roads", author: "I. Moss"), due_on: 9.days.ago)
    add_loan(member: add_member("Cleo"), book: add_book("Not late yet"), due_on: Date.current)

    expect(described_class.call).to eq([
                                         { member: "Ben", title: "Salt Roads", author: "I. Moss", days_late: 9 },
                                         { member: "Ana", title: "The Quiet River", author: "R. Vale", days_late: 2 }
                                       ])
  end

  it "runs the same number of queries however many loans there are" do
    add_late_loans(2)
    few = queries { described_class.call }
    Loan.find_each { |loan| ReturnBook.call(loan:) }
    add_member_count = 10
    add_member_count.times do |i|
      add_loan(member: add_member("More #{i}"), book: add_book("More #{i}", author: "More #{i}"), due_on: 1.day.ago)
    end

    expect(queries { described_class.call }).to eq(few)
  end

  it "raises if someone reads an association it did not load" do
    add_late_loans(1)

    expect { described_class.loans.first.notices.to_a }.to raise_error(ActiveRecord::StrictLoadingViolationError)
  end
end
