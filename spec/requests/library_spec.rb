# frozen_string_literal: true

RSpec.describe "The library API", type: :request do
  def json = response.parsed_body

  describe "POST /loans" do
    let(:member) { add_member }
    let(:book) { add_book }

    it "lends a book" do
      post "/loans", params: { member_id: member.id, book_id: book.id }

      expect(response).to have_http_status(:created)
      expect(json).to eq("id" => Loan.last.id, "due_on" => 21.days.from_now.to_date.iso8601)
    end

    it "explains a refusal" do
      add_loan(member: add_member("Ben"), book:)
      post "/loans", params: { member_id: member.id, book_id: book.id }

      expect(response).to have_http_status(:conflict)
      expect(json).to eq("error" => "no_copies")
    end

    it "answers 400 when something is missing" do
      post "/loans", params: { member_id: member.id }

      expect(response).to have_http_status(:bad_request)
    end

    it "answers 404 for a member or book that does not exist" do
      post "/loans", params: { member_id: 0, book_id: book.id }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /books" do
    it "gives a page and a cursor that leads to the next one" do
      %w[Birch Ash Cove].each { |title| add_book(title) }
      get "/books", params: { limit: 2 }
      expect(json["books"].pluck("title", "author")).to eq([["Ash", "R. Vale"], ["Birch", "R. Vale"]])

      get "/books", params: { limit: 2, after: json["next"] }
      expect(json["books"].pluck("title")).to eq(["Cove"])
      expect(json["next"]).to be_nil
    end

    it "answers 400 for a cursor it did not make" do
      get "/books", params: { after: "nonsense" }

      expect(response).to have_http_status(:bad_request)
    end
  end

  it "GET /books/popular lists the most borrowed books" do
    add_loan
    get "/books/popular"

    expect(json).to eq([{ "title" => "The Quiet River", "author" => "R. Vale", "loans" => 1 }])
  end
end
