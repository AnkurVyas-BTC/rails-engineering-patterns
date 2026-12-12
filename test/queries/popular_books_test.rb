# frozen_string_literal: true

require "test_helper"

class PopularBooksTest < ActiveSupport::TestCase
  setup { @cache = ActiveSupport::Cache::MemoryStore.new }

  test "ranks books by loans in the last 30 days" do
    lend(add_book("Dawn"), 1)
    lend(add_book("Ash"), 3)
    old = add_book("Old favourite")
    travel_to(40.days.ago) { lend(old, 5) }

    assert_equal [{ title: "Ash", author: "R. Vale", loans: 3 }, { title: "Dawn", author: "R. Vale", loans: 1 }],
                 popular
  end

  test "asks the database once, then reads the cache until it expires" do
    lend(add_book("Dawn"), 1)

    assert_equal(1, queries { popular })
    assert_equal(0, queries { popular })

    travel 11.minutes

    assert_equal(1, queries { popular })
  end

  test "caches an empty list too" do
    popular

    assert_equal(0, queries { popular })
  end

  private

  def popular = PopularBooks.call(cache: @cache)

  def lend(book, times)
    times.times { ReturnBook.call(loan: add_loan(member: Member.first || add_member, book:)) }
  end
end
