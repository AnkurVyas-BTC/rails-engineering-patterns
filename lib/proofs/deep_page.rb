# frozen_string_literal: true

module Proofs
  class DeepPage < Proof
    BOOKS = 100_000
    SKIP = 90_000

    about title: "Keep deep pages fast",
          story: "Someone reads 20 books, 90,000 books into a list of 100,000.",
          file: "app/queries/book_page.rb", show_time: true

    private

    def prepare
      author = Author.create!(name: "R. Vale")
      connection.execute(<<~SQL.squish)
        INSERT INTO books (author_id, title, isbn, created_at, updated_at)
        SELECT #{author.id}, 'Book ' || lpad(n::text, 6, '0'), n::text, now(), now() FROM generate_series(1, #{BOOKS}) n
      SQL
      connection.execute("VACUUM ANALYZE books")
      @last_read = Book.order(:title, :id).offset(SKIP - 1).first
    end

    def common_way = rows_read(Book.order(:title, :id).offset(SKIP).limit(20))
    def better_way = rows_read(BookPage.new(after: BookPage.cursor(@last_read), limit: 20).scope)

    # Asks Postgres how many rows it really read, not how many it returned,
    # and how long that took without counting Ruby's own time.
    def rows_read(scope)
      report = JSON.parse(connection.select_value("EXPLAIN (ANALYZE, FORMAT JSON) #{scope.to_sql}")).first
      @seconds = report["Execution Time"] / 1000
      node = report["Plan"]
      node = node["Plans"].first while node["Plans"]
      "#{count(node['Actual Rows'].to_i, 'row')} read"
    end

    def connection = ActiveRecord::Base.connection
  end
end
