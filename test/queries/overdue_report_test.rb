# frozen_string_literal: true

require "test_helper"

class OverdueReportTest < ActiveSupport::TestCase
  test "lists who has what, longest overdue first" do
    add_loan(member: add_member("Ana"), book: add_book("The Quiet River"), due_on: 2.days.ago)
    add_loan(member: add_member("Ben"), book: add_book("Salt Roads", author: "I. Moss"), due_on: 9.days.ago)
    add_loan(member: add_member("Cleo"), book: add_book("Not late yet"), due_on: Date.current)

    assert_equal [{ member: "Ben", title: "Salt Roads", author: "I. Moss", days_late: 9 },
                  { member: "Ana", title: "The Quiet River", author: "R. Vale", days_late: 2 }], OverdueReport.call
  end

  test "runs the same number of queries however many loans there are" do
    add_late_loans("First", 2)
    few = queries { OverdueReport.call }
    add_late_loans("More", 10)

    report = nil

    assert_equal(few, queries { report = OverdueReport.call })
    assert_equal 12, report.size
  end

  test "raises if someone reads an association it did not load" do
    add_late_loans("First", 1)

    assert_raises(ActiveRecord::StrictLoadingViolationError) { OverdueReport.loans.first.notices.to_a }
  end

  private

  def add_late_loans(name, count)
    count.times do |i|
      add_loan(member: add_member("#{name} #{i}"), book: add_book("#{name} #{i}", author: "#{name} #{i}"),
               due_on: 3.days.ago)
    end
  end
end
