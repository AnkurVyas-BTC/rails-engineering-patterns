# frozen_string_literal: true

require "test_helper"

class BookImportTest < ActiveSupport::TestCase
  test "adds new books and their authors" do
    result = import("111,Ash,I. Moss", "222,Birch,I. Moss", "333,Cove,R. Vale")

    assert_equal [3, []], [result.saved, result.rejected]
    assert_equal [["111", "Ash", "I. Moss"], ["222", "Birch", "I. Moss"], ["333", "Cove", "R. Vale"]], shelf
  end

  test "can run twice, and the second run only changes what is different" do
    import("111,Ash,I. Moss", "222,Birch,I. Moss")
    ids = Book.order(:isbn).ids
    unchanged = Book.find_by!(isbn: "222").updated_at
    import("111,Ash (2nd edition),R. Vale", "222,Birch,I. Moss")

    assert_equal [["111", "Ash (2nd edition)", "R. Vale"], ["222", "Birch", "I. Moss"]], shelf
    assert_equal ids, Book.order(:isbn).ids
    assert_equal unchanged, Book.find_by!(isbn: "222").updated_at
  end

  test "skips a bad row, says which row it was, and keeps the rest" do
    result = import("111,Ash,I. Moss", "222,,I. Moss", ",Cove,", "444,Dawn,R. Vale")

    assert_equal 2, result.saved
    assert_equal [{ row: 3, missing: ["title"] }, { row: 4, missing: %w[isbn author] }], result.rejected
  end

  test "numbers rows the way a spreadsheet does, past blank rows and titles with line breaks" do
    result = import("111,Ash,I. Moss", "", "222,\"Birch\nand Beech\",I. Moss", "333,,I. Moss")

    assert_equal [2, [{ row: 5, missing: ["title"] }]], [result.saved, result.rejected]
  end

  test "reads a file saved by Excel, which starts with an invisible mark" do
    assert_equal 1, import("111,Ash,I. Moss", header: "\uFEFFisbn,title,author").saved
  end

  test "uses the last row when a file lists the same book twice" do
    assert_equal 1, import("111,Ash,I. Moss", " 111 ,Ash again,I. Moss").saved
    assert_equal [["111", "Ash again", "I. Moss"]], shelf
  end

  test "does not need one query per row" do
    rows = Array.new(300) { |i| "#{i},Book #{i},Author #{i % 7}" }

    assert_operator queries { import(*rows) }, :<=, 5
    assert_equal 300, Book.count
  end

  test "works through a file larger than one batch" do
    stub_const(BookImport, :BATCH_SIZE, 2) do
      assert_equal 5, import("1,A,X", "2,B,Y", "3,C,X", "4,D,Z", "5,E,X").saved
    end

    assert_equal [5, 3], [Book.count, Author.count]
  end

  test "refuses a file without the right columns, before saving anything" do
    error = assert_raises(BookImport::BadFile) { import("111,Ash,I. Moss", header: "isbn,name,writer") }

    assert_equal "Missing columns: title, author", error.message
    assert_equal 0, Book.count
  end

  test "accepts an empty file" do
    result = import

    assert_equal [0, []], [result.saved, result.rejected]
  end

  test "always saves in the same order, so two imports cannot deadlock" do
    sql = []
    record = ->(*, payload) { sql << payload[:sql] if payload[:sql].start_with?("INSERT") }
    ActiveSupport::Notifications.subscribed(record, "sql.active_record") { import("3,C,Moss", "1,A,Ash", "2,B,Vale") }
    authors, books = sql

    assert_equal %w[Ash Moss Vale], authors.scan(/Moss|Ash|Vale/)
    assert_equal %w[1 2 3], books.scan(/'([123])'/).flatten
  end

  test "lets two imports of the same books run at the same time" do
    rows = Array.new(200) { |i| "#{i},Book #{i},Author #{i}" }
    at_once(4) { |i| import(*(i.even? ? rows : rows.reverse)) }

    assert_equal 200, Book.count
  end

  private

  def import(*lines, header: "isbn,title,author") = BookImport.call(StringIO.new([header, *lines].join("\n")))
  def shelf = Book.includes(:author).order(:isbn).map { |book| [book.isbn, book.title, book.author.name] }
end
