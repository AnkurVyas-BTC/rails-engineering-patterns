# frozen_string_literal: true

require "test_helper"

class BookPageTest < ActiveSupport::TestCase
  test "walks every book once, in order, even when titles repeat" do
    add_books(*%w[Dawn Ash Birch Ash Cove Ash])
    pages = every_page(limit: 2)

    assert_equal([%w[Ash Ash], %w[Ash Birch], %w[Cove Dawn]], pages.map { |page| titles(page) })
    assert_equal 6, pages.flat_map { |page| page.books.map(&:id) }.uniq.size
  end

  test "does not repeat or skip a book when one is added to an earlier page" do
    add_books(*%w[Birch Cove Dawn Elm])
    first = BookPage.new(limit: 2)
    first.books
    add_books("Ash")

    assert_equal %w[Dawn Elm], titles(BookPage.new(after: first.next_cursor, limit: 2))
  end

  test "has no next page at the end or in an empty library" do
    assert_nil BookPage.new.next_cursor

    add_books("Ash")

    assert_nil BookPage.new(limit: 1).next_cursor
  end

  test "keeps the page size sensible" do
    { 5000 => 100, 0 => 1, "abc" => 20, nil => 20 }.each do |asked, given|
      assert_equal given, BookPage.new(limit: asked).limit
    end
  end

  {
    "nonsense" => "nonsense",
    "nothing" => "",
    "no id" => Base64.urlsafe_encode64("[1]"),
    "an id that is text" => Base64.urlsafe_encode64('["a","b"]'),
    "broken text" => Base64.urlsafe_encode64("[\"\xFF\",1]"),
    "a null character" => Base64.urlsafe_encode64('["a\\u0000",1]'),
    "the wrong shape" => Base64.urlsafe_encode64("{}"),
    "an id too large for the database" => Base64.urlsafe_encode64('["a",99999999999999999999]')
  }.each do |problem, cursor|
    test "refuses a cursor with #{problem}" do
      assert_raises(BookPage::BadCursor) { BookPage.new(after: cursor).books }
    end
  end

  private

  def add_books(*titles) = titles.each { |title| add_book(title, copies: 0) }
  def titles(page) = page.books.map(&:title)

  def every_page(limit:)
    pages = [BookPage.new(limit:)]
    pages << BookPage.new(after: pages.last.next_cursor, limit:) while pages.last.next_cursor
    pages
  end
end
