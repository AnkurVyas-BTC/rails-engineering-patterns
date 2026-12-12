# frozen_string_literal: true

RSpec.describe Proofs::Demo do
  let(:output) { StringIO.new }

  def run(*argv) = described_class.new(argv, output:).run
  def text = output.string

  it "shows the story, both results and the file to copy" do
    expect(run("4")).to eq(0)
    expect(text).to include("4. ", "Common way   1 job for a loan that was never saved", "This repo    0 jobs",
                            "app/jobs/application_job.rb")
    expect(text).not_to include("5. ")
  end

  it "shows times only where time is the point" do
    run("6", "4")

    expect(text).to match(/90,020 rows read in [\d.]+ ms/)
    expect(text).to match(/0 jobs$/)
  end

  it "explains itself when the number is not on the list" do
    expect(run("99")).to eq(1)
    expect(text).to include("Pick a number from 1 to 8")
  end

  it "says how to start the database when it cannot reach one" do
    allow(ActiveRecord::Base.connection).to receive(:execute).and_raise(ActiveRecord::ConnectionNotEstablished)

    expect(run("1")).to eq(1)
    expect(text).to include("docker compose up -d db")
  end
end
