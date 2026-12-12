# frozen_string_literal: true

# Pattern: load everything a list needs up front, and make forgetting an error.
#
# Reading loan.member inside a loop runs one query per loan. It is quick with
# ten loans in development and slow with ten thousand in production.
#
# preload runs one query per table instead. strict_loading is the part people
# leave out: if someone later adds loan.notices to the list, it raises instead
# of quietly adding a query per row. It raises in production too, so have a test
# that builds the list, or set action_on_strict_loading_violation to :log there.
#
# Use it when: code loops over records and reads their associations.
# Skip strict_loading when: you are showing a single record. One extra query
# is not an N+1 problem.
class OverdueReport
  def self.call
    loans.map do |loan|
      book = loan.copy.book
      { member: loan.member.name, title: book.title, author: book.author.name,
        days_late: (Date.current - loan.due_on).to_i }
    end
  end

  def self.loans
    Loan.overdue.preload(:member, copy: { book: :author }).strict_loading.order(:due_on, :id)
  end
end
