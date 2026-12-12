# frozen_string_literal: true

class LoanMailer < ApplicationMailer
  def receipt(loan)
    notify(loan) { |title| "You borrowed #{title}" }
  end

  def overdue(loan)
    notify(loan) { |title| "#{title} is overdue" }
  end

  private

  def notify(loan)
    @loan = loan
    @title = loan.copy.book.title
    mail(to: loan.member.email, subject: yield(@title))
  end
end
