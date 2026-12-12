# frozen_string_literal: true

class BooksController < ApplicationController
  rescue_from(BookPage::BadCursor) { render json: { error: "bad_cursor" }, status: :bad_request }

  def index
    page = BookPage.new(after: params[:after], limit: params[:limit])
    books = page.books.map { |book| { id: book.id, title: book.title, author: book.author.name } }

    render json: { books:, next: page.next_cursor }
  end

  def popular
    render json: PopularBooks.call
  end
end
