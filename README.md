# Rails Engineering Patterns

Eight fixes for problems that only show up once a Rails app has real traffic and real data. Each one is a small file you
can copy, with a proof you can run: the common way and the better way, against the same database, with both results.

The setting is Riverside Library, a made-up town library that lends books.

| Problem | The common way | This repo |
| --- | --- | --- |
| One member sends 5 requests at once. The limit is 3 books. [Hold a limit](app/operations/check_out_book.rb) | 5 loans | 3 loans, 2 refused |
| 10 members want the same book at once. There are 3 copies. [Share out the last ones](app/operations/check_out_book.rb) | 1 loan, 9 errors, 2 copies left on the shelf | 3 loans, 7 refused |
| A queue runs the same job twice at the same moment. [Run a job twice safely](app/jobs/send_overdue_notice_job.rb) | 2 emails | 1 email |
| A job is queued, then the transaction rolls back. [Queue after commit](app/jobs/application_job.rb) | 1 job for a loan that was never saved | 0 jobs |
| A report lists 100 loans with their members and books. [Load a list](app/queries/overdue_report.rb) | 401 queries | 5 queries |
| Someone is 90,000 books into a list of 100,000. [Keep deep pages fast](app/queries/book_page.rb) | 90,020 rows read | 21 rows read |
| A busy cache entry expires. 20 requests arrive within a tenth of a second. [Expire calmly](app/queries/popular_books.rb) | 20 slow queries | 1 slow query |
| A file of 2,000 books needs importing. [Load a big file](app/imports/book_import.rb) | 6,100 queries | 6 queries |

The tests check every number in this table, so it cannot drift from the code.

## Run the proofs

You only need Docker. This sets up a throwaway database and runs all eight:

```
git clone https://github.com/AnkurVyas-BTC/rails-engineering-patterns.git
cd rails-engineering-patterns
docker compose run --rm demo
```

```
3. Run the same job twice safely
   A queue hands one overdue notice to two workers at the same moment.
   Common way   2 emails
   This repo    1 email
   Copy from    app/jobs/send_overdue_notice_job.rb
```

When you are done, `docker compose down -v` removes the database. If port 5544 is taken, run `export DB_PORT=5545` first.

To work on the code you need Ruby 3.3 or newer:

```
docker compose up -d db
bin/setup
bin/demo 3          # run one proof
bundle exec rake    # run the tests and RuboCop
```

## Use one in your app

Start from the comment at the top of the file. It says what goes wrong, why this fixes it, when to use it, and when a
simpler answer is better. The files use plain Rails and Postgres, with no base class to inherit from. Only the import needs
a gem, `csv`, on Ruby 3.4 and newer.

| To get | Copy | You also need |
| --- | --- | --- |
| Limits and last copies | `app/operations/check_out_book.rb` | An `on_loan` style column on the row you lock, the partial unique index from `db/schema.rb`, and jobs queued after commit |
| A job that is safe to run twice | `app/jobs/send_overdue_notice_job.rb` | A table with one row per notice, its unique index, and the `ATTEMPTS` number from `app/jobs/application_job.rb` |
| Jobs queued after commit | One line from `app/jobs/application_job.rb` | The line in `config/initializers/mail_after_commit.rb`, because that setting does not cover `deliver_later`. Also Rails 8.1.2 or newer, because `perform_all_later` ignored the setting before that |
| Deep pages | `app/queries/book_page.rb` | An index on the same columns, in the same order, as your sort |
| Bulk import | `app/imports/book_import.rb` | A unique index on the column that identifies a row, and one on `authors.name` |

## How the proofs stay honest

- **Both versions get the same data and the same timing.** A race might happen once in a thousand requests. The loan and
  job proofs wait 0.2 seconds at the risky moment, in both versions, so it happens on every run.
- **The cache proof spreads its requests out**, 5 milliseconds apart. This pattern is not a lock. Requests that look in the
  same instant can all run the query, and the file says what to do if that is too much.
- **The common versions are normal code**, the kind that passes review. They are in [`lib/proofs`](lib/proofs), next to
  the code that measures them.
- **Queries and rows are counted, not estimated.** The row counts come from Postgres's own `EXPLAIN ANALYZE`.
- **An unexpected error stops the proof**, so a bug cannot look like a pattern that works.
- **The demo also prints times for the last page and the import.** They are not in the table, because they depend on your
  machine.

## Choices worth explaining

**The lock is on the row that changes.** `copies.on_loan` repeats something the loans table already knows. It is there
because Postgres checks a locked row again before handing it over, and only notices changes to that row.

**The database has the last word.** The unique index on open loans stops a double loan even if someone adds a new code
path and forgets the lock.

**A refusal is a result, not an exception.** "No copies left" is a normal answer, so `CheckOutBook` returns it. The
controller turns it into a `409` with a reason.

**No promise of exactly once.** If a worker dies after the email is sent, or the mail server's answer is lost or comes too
late, the next run sends it again. A server that is always too late can cause up to 5 emails, one for each attempt. The
job's comment says so, because the choice between an extra email and a missing one is yours to make.

**Every pattern has a price, and its file names it.** Queueing after the commit means a crash in between can lose a job.
Sending an email under a lock holds a database connection until the mail server answers.

## The patterns in use

Three small endpoints use them the way an app would. This makes a fresh database with a few sample books and starts the
server. The front page lists what to try.

```
bin/rails db:reset
bin/rails server
```

```
$ curl -d member_id=1 -d book_id=1 localhost:3000/loans
{"id":2,"due_on":"2027-01-02"}

$ curl -d member_id=1 -d book_id=1 localhost:3000/loans
{"error":"no_copies"}
```

| Request | Answer |
| --- | --- |
| `POST /loans` with `member_id` and `book_id` | `201` with the loan, or `409` with `loan_limit` or `no_copies` |
| `GET /books?limit=20&after=...` | A page of books, and the cursor for the next one |
| `GET /books/popular` | The ten most borrowed books in the last 30 days |

## Limits

This is a set of examples, not an app to deploy. There is no login and no web page. Jobs use Rails' built-in queue, and
the cache is in memory. The patterns are tested on Postgres only: MySQL has no partial indexes, so the last line of
defence for loans would need another design there.

## Licence

[MIT](LICENSE). The library, its members and its books are all made up.
