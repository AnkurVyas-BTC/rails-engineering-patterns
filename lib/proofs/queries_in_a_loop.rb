# frozen_string_literal: true

module Proofs
  class QueriesInALoop < Proof
    about title: "Load a list without a query per row",
          story: "A report lists 100 overdue loans with the member, title and author.",
          file: "app/queries/overdue_report.rb"

    private

    def prepare
      100.times do |i|
        add_loan(member: add_member("Member #{i}"), book: add_book("Book #{i}", author: "Author #{i}"),
                 due_on: 1.day.ago)
      end
    end

    def common_way
      queries = QueryCounter.count do
        Loan.overdue.map { |loan| [loan.member.name, loan.copy.book.title, loan.copy.book.author.name] }
      end
      count(queries, "query")
    end

    def better_way = count(QueryCounter.count { OverdueReport.call }, "query")
  end
end
