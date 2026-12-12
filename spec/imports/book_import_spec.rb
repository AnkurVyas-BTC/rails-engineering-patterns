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

  it "skips a bad row, says which line it was, and keeps the rest" do
    result = import("111,Ash,I. Moss", "222,,I. Moss", ",Cove,", "444,Dawn,R. Vale")

    expect(result.saved).to eq(2)
    expect(result.rejected).to eq([{ line: 3, missing: ["title"] }, { line: 4, missing: %w[isbn author] }])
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

  it "always inserts authors in the same order, so two imports cannot deadlock on them" do
    inserts = []
    record = ->(*, payload) { inserts << payload[:sql] if payload[:sql].start_with?('INSERT INTO "authors"') }
    ActiveSupport::Notifications.subscribed(record, "sql.active_record") { import("1,A,Moss", "2,B,Ash", "3,C,Vale") }

    expect(inserts.sole.scan(/Moss|Ash|Vale/)).to eq(%w[Ash Moss Vale])
  end

  it "lets two imports of the same books run at the same time" do
    rows = Array.new(200) { |i| "#{i},Book #{i},Author #{i}" }
    at_once(4) { |i| import(*(i.even? ? rows : rows.reverse)) }

    expect(Book.count).to eq(200)
  end
end
