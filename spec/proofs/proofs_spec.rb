# frozen_string_literal: true

RSpec.describe Proofs do
  # The exact results the README shows. If a pattern stops working, or the
  # common way stops failing, this is where it turns up.
  expected = {
    "LoanLimit" => ["5 loans", "3 loans, 2 refused"],
    "LastCopies" => ["1 loan, 9 errors, 2 copies left on the shelf", "3 loans, 7 refused"],
    "JobRunsTwice" => ["2 emails", "1 email"],
    "JobForNothing" => ["1 job for a loan that was never saved", "0 jobs"],
    "QueriesInALoop" => ["401 queries", "5 queries"],
    "DeepPage" => ["90,020 rows read", "21 rows read"],
    "CacheStampede" => ["20 slow queries", "1 slow query"],
    "BulkImport" => ["6,100 queries", "6 queries"]
  }
  readme = Rails.root.join("README.md").then { |path| path.exist? ? path.read : "" }

  it "has a checked result for every proof" do
    expect(described_class::ALL.map { |proof| proof.name.demodulize }).to eq(expected.keys)
  end

  expected.each do |name, (common, better)|
    describe name do
      let(:proof) { described_class.const_get(name) }

      it "shows #{common} against #{better}" do
        result = proof.new.run

        expect([result.common, result.better]).to eq([common, better])
      end

      it "has the same numbers in the README, and points at a real file" do
        expect(readme).to include("| #{common} | #{better} |")
        expect(readme).to include("](#{proof.file})")
        expect(Rails.root.join(proof.file)).to exist
      end
    end
  end
end
