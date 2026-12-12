# frozen_string_literal: true

module Proofs
  class CacheStampede < Proof
    REQUESTS = 20

    about title: "Let a busy cache entry expire calmly",
          story: "20 requests arrive within a tenth of a second, just after the entry expired.",
          file: "app/queries/popular_books.rb"

    # The real query is quick on this little data, so this one is slowed down.
    class SlowBooks < PopularBooks
      @runs = Queue.new

      class << self
        attr_reader :runs

        def query
          runs << true
          sleep Proof::PAUSE * 2
          super
        end
      end
    end

    private

    def common_way
      slow_queries { |cache| cache.fetch(PopularBooks::KEY, expires_in: PopularBooks::LIFETIME) { SlowBooks.query } }
    end

    def better_way = slow_queries { |cache| SlowBooks.call(cache:) }

    def slow_queries
      cache = ActiveSupport::Cache::MemoryStore.new
      cache.write(PopularBooks::KEY, [], expires_in: 0.05)
      sleep 0.1
      SlowBooks.runs.clear
      AtOnce.run(REQUESTS) do |i|
        sleep 0.1 * i / REQUESTS
        yield cache
      end
      count(SlowBooks.runs.size, "slow query")
    end
  end
end
