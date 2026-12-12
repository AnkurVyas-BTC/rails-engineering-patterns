# frozen_string_literal: true

RSpec.describe PopularBooks do
  let(:cache) { ActiveSupport::Cache::MemoryStore.new }

  def lend(book, times)
    times.times { ReturnBook.call(loan: add_loan(member: Member.first || add_member, book:)) }
  end

  it "ranks books by loans in the last 30 days" do
    lend(add_book("Dawn"), 1)
    lend(add_book("Ash"), 3)
    old = add_book("Old favourite")
    travel_to(40.days.ago) { lend(old, 5) }

    expect(described_class.call(cache:)).to eq([{ title: "Ash", author: "R. Vale", loans: 3 },
                                                { title: "Dawn", author: "R. Vale", loans: 1 }])
  end

  it "asks the database once, then reads the cache until it expires" do
    lend(add_book("Dawn"), 1)
    expect(queries { described_class.call(cache:) }).to eq(1)
    expect(queries { described_class.call(cache:) }).to eq(0)

    travel 11.minutes
    expect(queries { described_class.call(cache:) }).to eq(1)
  end

  it "caches an empty list too" do
    described_class.call(cache:)

    expect(queries { described_class.call(cache:) }).to eq(0)
  end
end
