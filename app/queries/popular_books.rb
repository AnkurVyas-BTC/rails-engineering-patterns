# frozen_string_literal: true

# Pattern: a cache that does not collapse at the moment it expires.
#
# When a busy entry expires, every request that arrives next finds nothing and
# runs the slow query at the same time. That is a cache stampede.
#
# With race_condition_ttl, the first request to notice puts the old value back
# for a short time and works out the new one. Everyone else gets the old value
# and does not wait.
#
# It has limits. It only helps if the entry expired less than
# race_condition_ttl ago, and it cannot help when there is no old value, such
# as after a deploy that clears the cache. It is also not a lock: requests that
# look in the same instant, before the old value is back, all run the query. If
# even that is too much, refresh the entry from a scheduled job instead.
#
# This stores plain values, not records, so a deploy that changes Book cannot
# break what is already cached. Change the version in KEY when the shape changes.
#
# Use it when: the query is slow, many people ask, and slightly old is fine.
# Skip it when: an index would fix the query. Try that first.
class PopularBooks
  KEY = "popular_books/v1"
  LIFETIME = 10.minutes
  GRACE = 30.seconds

  def self.call(cache: Rails.cache)
    cache.fetch(KEY, expires_in: LIFETIME, race_condition_ttl: GRACE) { query }
  end

  def self.query
    Book.joins(:author, copies: :loans)
        .where(loans: { created_at: 30.days.ago.. })
        .group("books.id", "books.title", "authors.name")
        .order(Arel.sql("COUNT(*) DESC, books.title, books.id"))
        .limit(10)
        .pluck("books.title", "authors.name", Arel.sql("COUNT(*)"))
        .map { |title, author, loans| { title:, author:, loans: } }
  end
end
