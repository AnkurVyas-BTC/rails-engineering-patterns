# frozen_string_literal: true

RSpec.describe BookImport do
  def import(*lines, header: "isbn,title,author")
    described_class.call(StringIO.new([header, *lines].join("\n")))
  end

  def shelf = Book.includes(:author).order(:isbn).map { |book| [book.isbn, book.title, book.author.name] }

  it "adds new books and their authors" do
    result = import("111,Ash,I. Moss", "222,Birch,I. Moss", "333,Cove,R. Vale")

    expect(result).to have_attributes(saved: 3, rejected: [])
    expect(shelf).to eq([["111", "Ash", "I. Moss"], ["222", "Birch", "I. Moss"], ["333", "Cove", "R. Vale"]])
  end

  it "can run twice, and the second run only changes what is different" do
    import("111,Ash,I. Moss", "222,Birch,I. Moss")
    ids = Book.order(:isbn).ids
    unchanged = Book.find_by!(isbn: "222").updated_at
    import("111,Ash (2nd edition),R. Vale", "222,Birch,I. Moss")

    expect(shelf).to eq([["111", "Ash (2nd edition)", "R. Vale"], ["222", "Birch", "I. Moss"]])
    expect(Book.order(:isbn).ids).to eq(ids)
    expect(Book.find_by!(isbn: "222").updated_at).to eq(unchanged)
  end

  it "skips a bad row, says which row it was, and keeps the rest" do
    result = import("111,Ash,I. Moss", "222,,I. Moss", ",Cove,", "444,Dawn,R. Vale")

    expect(result.saved).to eq(2)
    expect(result.rejected).to eq([{ row: 3, missing: ["title"] }, { row: 4, missing: %w[isbn author] }])
  end

  it "numbers rows the way a spreadsheet does, past blank rows and titles with line breaks" do
    result = import("111,Ash,I. Moss", "", "222,\"Birch\nand Beech\",I. Moss", "333,,I. Moss")

    expect(result).to have_attributes(saved: 2, rejected: [{ row: 5, missing: ["title"] }])
  end

  it "reads a file saved by Excel, which starts with an invisible mark" do
    expect(import("111,Ash,I. Moss", header: "\uFEFFisbn,title,author").saved).to eq(1)
  end

  it "uses the last row when a file lists the same book twice" do
    expect(import("111,Ash,I. Moss", " 111 ,Ash again,I. Moss").saved).to eq(1)
    expect(shelf).to eq([["111", "Ash again", "I. Moss"]])
  end

  it "does not need one query per row" do
    rows = Array.new(300) { |i| "#{i},Book #{i},Author #{i % 7}" }

    expect(queries { import(*rows) }).to be <= 5
    expect(Book.count).to eq(300)
  end

  it "works through a file larger than one batch" do
    stub_const("BookImport::BATCH_SIZE", 2)

    expect(import("1,A,X", "2,B,Y", "3,C,X", "4,D,Z", "5,E,X").saved).to eq(5)
    expect(Author.count).to eq(3)
  end

  it "refuses a file without the right columns, before saving anything" do
    expect { import("111,Ash,I. Moss", header: "isbn,name,writer") }
      .to raise_error(described_class::BadFile, "Missing columns: title, author")
  end

  it "accepts an empty file" do
    expect(import).to have_attributes(saved: 0, rejected: [])
  end

  it "always saves in the same order, so two imports cannot deadlock" do
    sql = []
    record = ->(*, payload) { sql << payload[:sql] if payload[:sql].start_with?("INSERT") }
    ActiveSupport::Notifications.subscribed(record, "sql.active_record") { import("3,C,Moss", "1,A,Ash", "2,B,Vale") }
    authors, books = sql

    expect(authors.scan(/Moss|Ash|Vale/)).to eq(%w[Ash Moss Vale])
    expect(books.scan(/'([123])'/).flatten).to eq(%w[1 2 3])
  end

  it "lets two imports of the same books run at the same time" do
    rows = Array.new(200) { |i| "#{i},Book #{i},Author #{i}" }
    at_once(4) { |i| import(*(i.even? ? rows : rows.reverse)) }

    expect(Book.count).to eq(200)
  end
end
