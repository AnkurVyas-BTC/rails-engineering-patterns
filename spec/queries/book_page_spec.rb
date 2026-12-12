# frozen_string_literal: true

RSpec.describe BookPage do
  def titles(page) = page.books.map(&:title)

  def every_page(limit:)
    pages = [described_class.new(limit:)]
    pages << described_class.new(after: pages.last.next_cursor, limit:) while pages.last.next_cursor
    pages
  end

  it "walks every book once, in order, even when titles repeat" do
    %w[Dawn Ash Birch Ash Cove Ash].each { |title| add_book(title, copies: 0) }
    pages = every_page(limit: 2)

    expect(pages.map { |page| titles(page) }).to eq([%w[Ash Ash], %w[Ash Birch], %w[Cove Dawn]])
    expect(pages.flat_map { |page| page.books.map(&:id) }.uniq.size).to eq(6)
  end

  it "does not repeat or skip a book when one is added to an earlier page" do
    %w[Birch Cove Dawn Elm].each { |title| add_book(title, copies: 0) }
    first = described_class.new(limit: 2)
    first.books
    add_book("Ash", copies: 0)

    expect(titles(described_class.new(after: first.next_cursor, limit: 2))).to eq(%w[Dawn Elm])
  end

  it "has no next page at the end or in an empty library" do
    expect(described_class.new.next_cursor).to be_nil
    add_book
    expect(described_class.new(limit: 1).next_cursor).to be_nil
  end

  it "keeps the page size sensible" do
    expect(described_class.new(limit: 5000).limit).to eq(100)
    expect(described_class.new(limit: 0).limit).to eq(1)
    expect(described_class.new(limit: "abc").limit).to eq(20)
    expect(described_class.new(limit: nil).limit).to eq(20)
  end

  ["nonsense", "", Base64.urlsafe_encode64("[1]"), Base64.urlsafe_encode64('["a","b"]'),
   Base64.urlsafe_encode64("[\"\xFF\",1]"), Base64.urlsafe_encode64('["a\\u0000",1]'),
   Base64.urlsafe_encode64("{}"), Base64.urlsafe_encode64('["a",99999999999999999999]')].each do |cursor|
    it "refuses the cursor #{cursor.inspect}" do
      expect { described_class.new(after: cursor).books }.to raise_error(described_class::BadCursor)
    end
  end
end
