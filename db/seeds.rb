# frozen_string_literal: true

# A few made-up books, so there is something to try the endpoints with. Safe to
# run more than once.

ana, = %w[Ana Ben].map { |name| Member.find_or_create_by!(name:, email: "#{name.downcase}@example.com") }

shelf = {
  "The Quiet River" => "R. Vale",
  "Salt and Cedar" => "I. Moss",
  "A Map of Small Hours" => "R. Vale",
  "Winter Bees" => "T. Okafor"
}
books = shelf.map.with_index(1) do |(title, author), number|
  Book.find_or_create_by!(isbn: "sample-#{number}") do |book|
    book.assign_attributes(title:, author: Author.find_or_create_by!(name: author))
  end
end

books.each { |book| book.copies.create! if book.copies.none? }

# One loan that was returned, so the list of popular books is not empty.
copy = books.last.copies.first
ana.loans.create!(copy:, due_on: Date.current, returned_at: Time.current) if copy.loans.none?
