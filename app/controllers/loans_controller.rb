# frozen_string_literal: true

class LoansController < ApplicationController
  def create
    member = Member.find(params.expect(:member_id))
    book = Book.find(params.expect(:book_id))
    result = CheckOutBook.call(member:, book:)

    if result.success?
      render json: result.loan.slice(:id, :due_on), status: :created
    else
      render json: { error: result.error }, status: :conflict
    end
  end
end
