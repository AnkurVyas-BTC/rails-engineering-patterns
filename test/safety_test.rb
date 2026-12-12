# frozen_string_literal: true

require "test_helper"
require "open3"

# The proofs and tests empty every table, so they must never reach a database
# that belongs to something else.
class SafetyTest < ActiveSupport::TestCase
  test "refuses to empty a database that is not this repo's own" do
    add_member

    ActiveRecord::Base.connection.stub(:current_database, "someone_elses_app") do
      assert_match(/someone_elses_app/, assert_raises(RuntimeError) { empty_library }.message)
    end

    assert_equal 1, Member.count
  end

  test "ignores DATABASE_URL, which may point at another app" do
    other = "postgres://nobody:nothing@localhost:1/someone_elses_app"
    shell = { "DATABASE_URL" => other, "PRIMARY_DATABASE_URL" => other }
    command = ["bin/rails", "runner", "puts ActiveRecord::Base.connection_db_config.database"]
    output, = Open3.capture2e(shell, *command, chdir: Rails.root.to_s)

    assert_equal "rails_engineering_patterns_test", output.strip
  end
end
