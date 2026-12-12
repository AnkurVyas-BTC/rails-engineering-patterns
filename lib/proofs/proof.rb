# frozen_string_literal: true

module Proofs
  # One comparison. A subclass says what happens, and does it two ways.
  # Each way starts from the same data and returns its result as text.
  class Proof
    include SampleData

    # Races are rare in development and daily in production. The proofs wait
    # this long at the risky moment, in both versions, so the race happens on
    # every run instead of one run in a hundred.
    PAUSE = 0.2

    Result = Data.define(:common, :better, :common_seconds, :better_seconds)

    class << self
      attr_reader :title, :story, :file

      # show_time is for proofs where the saving is time, not correctness.
      def about(title:, story:, file:, show_time: false)
        @title = title
        @story = story
        @file = file
        @show_time = show_time
      end

      def show_time? = @show_time
    end

    def run
      common, common_seconds = measure { common_way }
      better, better_seconds = measure { better_way }
      Result.new(common:, better:, common_seconds:, better_seconds:)
    end

    private

    # Subclasses add the records they need.
    def prepare; end

    def measure
      empty_library
      prepare
      @seconds = nil
      started = now
      result = yield
      [result, @seconds || (now - started)]
    end

    def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    def count(number, thing)
      "#{ActiveSupport::NumberHelper.number_to_delimited(number)} #{thing.pluralize(number)}"
    end
  end
end
