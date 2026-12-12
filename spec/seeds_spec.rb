# frozen_string_literal: true

RSpec.describe "db/seeds.rb" do
  it "adds enough to try the endpoints, and can run twice" do
    2.times { Rails.application.load_seed }

    expect(Member.count).to eq(2)
    expect(CheckOutBook.call(member: Member.first, book: Book.first)).to be_success
    expect(PopularBooks.query).not_to be_empty
  end
end
