# frozen_string_literal: true

module Proofs
  # Runs a block in several threads that start together, each with its own
  # database connection. Returns what each one returned.
  #
  # An error named in expect is returned like a result. Any other error is
  # raised, so a bug cannot pass for a pattern that works.
  module AtOnce
    def self.run(count, expect: [], &block)
      gate = Queue.new
      threads = Array.new(count) { |index| start(gate, index, Array(expect), &block) }
      sleep 0.01 until gate.num_waiting == count || threads.none?(&:alive?)
      count.times { gate << :go }
      threads.map(&:value)
    end

    def self.start(gate, index, expected)
      Thread.new do
        Thread.current.report_on_exception = false
        ActiveRecord::Base.connection_pool.with_connection do |connection|
          connection.select_value("SELECT 1") # Connect before the race starts.
          gate.pop
          yield index
        rescue *expected => e
          e
        end
      end
    end
    private_class_method :start
  end
end
