# frozen_string_literal: true

module Proofs
  class BulkImport < Proof
    ROWS = 2_000
    AUTHORS = 100

    about title: "Load a big file",
          story: "A supplier sends 2,000 books by 100 authors.",
          file: "app/imports/book_import.rb", show_time: true

    private

    def prepare
      @file = CSV.generate do |csv|
        csv << BookImport::COLUMNS
        ROWS.times { |i| csv << [i, "Book #{i}", "Author #{i % AUTHORS}"] }
      end
    end

    def common_way
      queries = QueryCounter.count do
        CSV.parse(@file, headers: true) do |row|
          author = Author.find_or_create_by!(name: row["author"])
          Book.find_or_initialize_by(isbn: row["isbn"]).update!(title: row["title"], author:)
        end
      end
      count(queries, "query")
    end

    def better_way = count(QueryCounter.count { BookImport.call(StringIO.new(@file)) }, "query")
  end
end
