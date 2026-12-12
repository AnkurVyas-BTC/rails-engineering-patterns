# frozen_string_literal: true

# Pattern: pages that stay fast however deep you go (keyset pagination).
#
# OFFSET 90000 makes the database read 90,000 rows and throw them away. It also
# repeats a book when someone adds one while you are reading, and skips a book
# when someone removes one.
#
# This remembers the last row of the page and asks for the rows after it, which
# an index on (title, id) can jump straight to. The id is there because titles
# repeat, and the order has to be exact.
#
# Use it when: the list is long, or people scroll or sync through all of it.
# Skip it when: people need to jump to page 7. This can only go to the next one.
class BookPage
  DEFAULT_LIMIT = 20
  MAX_LIMIT = 100
  IDS = 1..((2**63) - 1)

  class BadCursor < StandardError; end

  attr_reader :limit

  # The cursor for the page that starts after this book.
  def self.cursor(book) = Base64.urlsafe_encode64(JSON.generate([book.title, book.id]))

  def initialize(after: nil, limit: nil)
    @after = after
    @limit = (Integer(limit, exception: false) || DEFAULT_LIMIT).clamp(1, MAX_LIMIT)
  end

  def books = rows.first(limit)

  # Nil on the last page. Fetching one extra row is cheaper than counting.
  def next_cursor
    self.class.cursor(books.last) if rows.size > limit
  end

  def scope
    books = Book.order(:title, :id).limit(limit + 1)
    @after ? books.where("(title, id) > (?, ?)", *position) : books
  end

  private

  def rows = @rows ||= scope.preload(:author).to_a

  # The cursor comes back from the client, so check it like any other input.
  def position
    title, id = JSON.parse(Base64.urlsafe_decode64(@after))
    raise BadCursor unless title.is_a?(String) && title.valid_encoding? && title.exclude?("\0")
    raise BadCursor unless id.is_a?(Integer) && IDS.cover?(id)

    [title, id]
  rescue ArgumentError, JSON::ParserError, NoMethodError
    raise BadCursor
  end
end
