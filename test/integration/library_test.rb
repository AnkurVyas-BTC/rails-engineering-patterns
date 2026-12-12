# frozen_string_literal: true

require "test_helper"

class LibraryTest < ActionDispatch::IntegrationTest
  test "POST /loans lends a book" do
    post "/loans", params: { member_id: add_member.id, book_id: add_book.id }

    assert_response :created
    assert_equal({ "id" => Loan.last.id, "due_on" => 21.days.from_now.to_date.iso8601 }, json)
  end

  test "POST /loans explains a refusal" do
    book = add_book
    add_loan(member: add_member("Ben"), book:)
    post "/loans", params: { member_id: add_member.id, book_id: book.id }

    assert_response :conflict
    assert_equal({ "error" => "no_copies" }, json)
  end

  test "POST /loans answers 400 when something is missing" do
    post "/loans", params: { member_id: add_member.id }

    assert_response :bad_request
  end

  test "POST /loans answers 404 for a member or book that does not exist" do
    post "/loans", params: { member_id: 0, book_id: add_book.id }

    assert_response :not_found
  end

  test "GET /books gives a page and a cursor that leads to the next one" do
    %w[Birch Ash Cove].each { |title| add_book(title) }
    get "/books", params: { limit: 2 }

    assert_equal [["Ash", "R. Vale"], ["Birch", "R. Vale"]], json["books"].pluck("title", "author")

    get "/books", params: { limit: 2, after: json["next"] }

    assert_equal ["Cove"], json["books"].pluck("title")
    assert_nil json.fetch("next")
  end

  test "GET /books answers 400 for a cursor it did not make" do
    get "/books", params: { after: "nonsense" }

    assert_response :bad_request
  end

  test "GET /books/popular lists the most borrowed books" do
    add_loan
    get "/books/popular"

    assert_equal [{ "title" => "The Quiet River", "author" => "R. Vale", "loans" => 1 }], json
  end

  test "the front page says what to try, and every address it names exists" do
    get "/"

    assert_response :ok
    assert_equal 3, json.fetch("try").size
    json["try"].each do |request|
      verb, path = request.split

      assert_nothing_raised { Rails.application.routes.recognize_path(path, method: verb) }
    end
  end

  private

  def json = response.parsed_body
end
