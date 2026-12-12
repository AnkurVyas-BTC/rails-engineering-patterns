# frozen_string_literal: true

require "test_helper"

class ProofsTest < ActiveSupport::TestCase
  # The exact results the README shows. If a pattern stops working, or the
  # common way stops failing, this is where it turns up.
  EXPECTED = {
    "LoanLimit" => ["5 loans", "3 loans, 2 refused"],
    "LastCopies" => ["1 loan, 9 errors, 2 copies left on the shelf", "3 loans, 7 refused"],
    "JobRunsTwice" => ["2 emails", "1 email"],
    "JobForNothing" => ["1 job for a loan that was never saved", "0 jobs"],
    "QueriesInALoop" => ["401 queries", "5 queries"],
    "DeepPage" => ["90,020 rows read", "21 rows read"],
    "CacheStampede" => ["20 slow queries", "1 slow query"],
    "BulkImport" => ["6,100 queries", "6 queries"]
  }.freeze

  test "has a checked result for every proof" do
    assert_equal(EXPECTED.keys, Proofs::ALL.map { |proof| proof.name.demodulize })
  end

  EXPECTED.each do |name, (common, better)|
    test "#{name} shows #{common} against #{better}" do
      result = Proofs.const_get(name).new.run

      assert_equal [common, better], [result.common, result.better]
    end

    test "#{name} has the same numbers in the README, and points at a real file" do
      file = Proofs.const_get(name).file
      readme = Rails.root.join("README.md").read

      assert_includes readme, "| #{common} | #{better} |"
      assert_includes readme, "](#{file})"
      assert_path_exists Rails.root.join(file)
    end
  end
end
