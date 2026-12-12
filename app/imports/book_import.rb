# frozen_string_literal: true

# Pattern: load a large file in batches, and make it safe to run again.
#
# Saving one record at a time costs several queries per row. upsert_all sends a
# whole batch in one statement, and the unique index on isbn decides whether
# each row is new or an update. So if an import stops halfway, fix the cause and
# run it again from the start.
#
# upsert_all skips validations and callbacks. Anything they would have caught
# has to be checked here, which is why bad rows are found first and reported
# with the row number a spreadsheet would show.
#
# Rows are sorted before saving so that two imports running at once lock them
# in the same order. Otherwise each could wait for the other, a deadlock. Do not
# wrap the whole import in one transaction: the order only holds within a batch.
#
# Use it when: there are thousands of rows, or the file arrives more than once.
# Skip it when: each row needs its callbacks to run. Save them one at a time.
class BookImport
  COLUMNS = %w[isbn title author].freeze
  BATCH_SIZE = 1_000
  FIRST_ROW = 2 # Row 1 is the header.

  # Excel puts this invisible character at the start of a UTF-8 file.
  MARK = "\uFEFF"

  Result = Data.define(:saved, :rejected)

  class BadFile < StandardError; end

  # Takes an open file or any other IO, and reads it one row at a time.
  def self.call(io) = new(io).call

  def initialize(io)
    @csv = CSV.new(io, headers: true, header_converters: ->(name) { name.delete_prefix(MARK) })
    @saved = 0
    @rejected = []
  end

  def call
    good_rows.each_slice(BATCH_SIZE) { |rows| save(rows) }
    Result.new(saved: @saved, rejected: @rejected)
  end

  private

  def good_rows
    Enumerator.new do |good|
      @csv.each.with_index(FIRST_ROW) do |line, number|
        check_columns
        next if line.fields.none?

        row, missing = read(line)
        missing.empty? ? good << row : @rejected << { row: number, missing: }
      end
    end
  end

  def read(line)
    row = COLUMNS.index_with { |column| line[column].to_s.strip }
    [row, COLUMNS.select { |column| row[column].empty? }]
  end

  def check_columns
    missing = COLUMNS - @csv.headers
    raise BadFile, "Missing columns: #{missing.join(', ')}" if missing.any?
  end

  def save(rows)
    rows = one_per_isbn(rows)
    authors = author_ids(rows.pluck("author").uniq.sort)
    books = rows.map { |row| { isbn: row["isbn"], title: row["title"], author_id: authors.fetch(row["author"]) } }

    Book.upsert_all(books, unique_by: :isbn)
    @saved += books.size
  end

  # One statement cannot update the same row twice, so the last one wins.
  def one_per_isbn(rows)
    rows.index_by { |row| row["isbn"] }.sort.map(&:last)
  end

  def author_ids(names)
    Author.insert_all(names.map { |name| { name: } }, unique_by: :name)
    Author.where(name: names).pluck(:name, :id).to_h
  end
end
