# frozen_string_literal: true

module Proofs
  # The bin/demo command. Runs every proof, or the ones whose numbers are given.
  class Demo
    def initialize(argv, output: $stdout)
      @argv = argv
      @output = output
    end

    # Returns the exit status.
    def run
      numbers = @argv.empty? ? [*1..ALL.size] : @argv.map { |text| Integer(text, exception: false) }
      return finish("Pick a number from 1 to #{ALL.size}, or none to run them all.", 1) unless numbers.all?(1..ALL.size)

      numbers.each { |number| show(number, ALL[number - 1]) }
      finish("Every result above was just measured in your own database.", 0)
    rescue ActiveRecord::ConnectionNotEstablished
      finish("Cannot reach Postgres. Start it with: docker compose up -d db", 1)
    end

    private

    def show(number, proof)
      result = proof.new.run
      @output.puts "#{number}. #{proof.title}", "   #{proof.story}",
                   "   Common way   #{result.common}#{time(proof, result.common_seconds)}",
                   "   This repo    #{result.better}#{time(proof, result.better_seconds)}",
                   "   Copy from    #{proof.file}", ""
    end

    def time(proof, seconds)
      return unless proof.show_time?

      milliseconds = seconds * 1000
      " in #{milliseconds < 10 ? format('%.2f', milliseconds) : milliseconds.round} ms"
    end

    def finish(text, status)
      @output.puts(text)
      status
    end
  end
end
