# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_12_000001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "authors", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_authors_on_name", unique: true
  end

  create_table "books", force: :cascade do |t|
    t.bigint "author_id", null: false
    t.string "title", null: false
    t.string "isbn", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_id"], name: "index_books_on_author_id"
    t.index ["isbn"], name: "index_books_on_isbn", unique: true
    t.index ["title", "id"], name: "index_books_on_title_and_id"
  end

  create_table "copies", force: :cascade do |t|
    t.bigint "book_id", null: false
    t.boolean "on_loan", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["book_id"], name: "index_copies_on_book_id"
  end

  create_table "loans", force: :cascade do |t|
    t.bigint "member_id", null: false
    t.bigint "copy_id", null: false
    t.date "due_on", null: false
    t.datetime "returned_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["copy_id"], name: "one_open_loan_per_copy", unique: true, where: "(returned_at IS NULL)"
    t.index ["due_on"], name: "open_loans_by_due_date", where: "(returned_at IS NULL)"
    t.index ["member_id"], name: "index_loans_on_member_id"
  end

  create_table "members", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "notices", force: :cascade do |t|
    t.bigint "loan_id", null: false
    t.string "kind", null: false
    t.datetime "sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["loan_id", "kind"], name: "index_notices_on_loan_id_and_kind", unique: true
  end

  add_foreign_key "books", "authors"
  add_foreign_key "copies", "books"
  add_foreign_key "loans", "copies"
  add_foreign_key "loans", "members"
  add_foreign_key "notices", "loans"
end
