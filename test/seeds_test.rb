# frozen_string_literal: true

require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  test "adds enough to try the endpoints, and can run twice" do
    2.times { Rails.application.load_seed }

    assert_equal 2, Member.count
    assert_predicate CheckOutBook.call(member: Member.first, book: Book.first), :success?
    assert_not_empty PopularBooks.query
  end
end
