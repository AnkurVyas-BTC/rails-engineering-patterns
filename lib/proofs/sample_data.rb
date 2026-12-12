# frozen_string_literal: true

module Proofs
  # Small made-up records for the proofs and the specs.
  module SampleData
    def empty_library
      database = ActiveRecord::Base.connection.current_database
      raise "Refusing to empty #{database}" unless database.start_with?("rails_engineering_patterns_")

      tables = %w[notices loans copies books authors members].join(", ")
      ActiveRecord::Base.connection.execute("TRUNCATE #{tables} RESTART IDENTITY CASCADE")
    end

    def add_member(name = "Ana")
      Member.create!(name:, email: "#{name.parameterize}@example.com")
    end

    def add_book(title = "The Quiet River", copies: 1, author: "R. Vale")
      book = Book.create!(title:, isbn: SecureRandom.uuid, author: Author.find_or_create_by!(name: author))
      copies.times { book.copies.create! }
      book
    end

    def add_loan(member: add_member, book: add_book, due_on: 21.days.from_now)
      copy = book.copies.available.first!
      copy.update!(on_loan: true)
      Loan.create!(member:, copy:, due_on:)
    end
  end
end
