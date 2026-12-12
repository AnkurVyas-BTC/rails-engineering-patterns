# frozen_string_literal: true

module QueryHelpers
  def queries(&) = Proofs::QueryCounter.count(&)

  # Raises if the block has to wait for another connection's lock.
  def with_lock_timeout
    ActiveRecord::Base.connection_pool.with_connection do |connection|
      connection.transaction do
        connection.execute("SET LOCAL lock_timeout = '200ms'")
        yield
      end
    end
  end

  # Runs the block in several threads that all start at the same moment.
  def at_once(count, &) = Proofs::AtOnce.run(count, &)
end
