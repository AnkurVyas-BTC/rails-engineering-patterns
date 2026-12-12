# frozen_string_literal: true

class CreateLibrary < ActiveRecord::Migration[8.1]
  def change
    create_people_and_books
    create_loans
    create_notices
  end

  private

  def create_people_and_books
    create_table :members do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.timestamps
    end
    create_table :authors do |t|
      t.string :name, null: false, index: { unique: true }
      t.timestamps
    end
    create_table :books do |t|
      t.references :author, null: false, foreign_key: true
      t.string :title, null: false
      t.string :isbn, null: false, index: { unique: true }
      t.timestamps
      # Serves keyset pagination: the same columns, in the same order, as the sort.
      t.index %i[title id]
    end
    create_table :copies do |t|
      t.references :book, null: false, foreign_key: true
      t.boolean :on_loan, null: false, default: false
      t.timestamps
    end
  end

  def create_loans
    create_table :loans do |t|
      t.references :member, null: false, foreign_key: true
      t.references :copy, null: false, foreign_key: true, index: false
      t.date :due_on, null: false
      t.datetime :returned_at
      t.timestamps
      # The last line of defence: one open loan per copy, whatever the code does.
      t.index :copy_id, unique: true, where: "returned_at IS NULL", name: "one_open_loan_per_copy"
      t.index :due_on, where: "returned_at IS NULL", name: "open_loans_by_due_date"
    end
  end

  def create_notices
    create_table :notices do |t|
      t.references :loan, null: false, foreign_key: true, index: false
      t.string :kind, null: false
      t.datetime :sent_at
      t.timestamps
      t.index %i[loan_id kind], unique: true
    end
  end
end
