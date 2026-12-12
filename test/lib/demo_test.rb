# frozen_string_literal: true

require "test_helper"

class DemoTest < ActiveSupport::TestCase
  setup { @output = StringIO.new }

  test "shows the story, both results and the file to copy" do
    assert_equal 0, demo("4")
    ["4. ", "Common way   1 job for a loan that was never saved", "This repo    0 jobs",
     "app/jobs/application_job.rb"].each { |part| assert_includes text, part }
    assert_not_includes text, "5. "
  end

  test "shows times only where time is the point" do
    demo("6", "4")

    assert_match(/90,020 rows read in [\d.]+ ms/, text)
    assert_match(/0 jobs$/, text)
  end

  test "explains itself when the number is not on the list" do
    assert_equal 1, demo("99")
    assert_includes text, "Pick a number from 1 to 8"
  end

  test "says how to start the database when it cannot reach one" do
    ActiveRecord::Base.connection.stub(:execute, ->(*) { raise ActiveRecord::ConnectionNotEstablished }) do
      assert_equal 1, demo("1")
    end

    assert_includes text, "docker compose up -d db"
  end

  private

  def demo(*argv) = Proofs::Demo.new(argv, output: @output).run
  def text = @output.string
end
