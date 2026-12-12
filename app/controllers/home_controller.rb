# frozen_string_literal: true

class HomeController < ApplicationController
  TRY = ["GET /books", "GET /books/popular", "POST /loans with member_id and book_id"].freeze

  def show = render(json: { name: "Riverside Library", try: TRY })
end
