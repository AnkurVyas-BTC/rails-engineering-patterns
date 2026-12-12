# frozen_string_literal: true

require "open3"

# The proofs and specs empty every table, so they must never reach a database
# that belongs to something else.
RSpec.describe "Keeping away from other databases" do
  it "refuses to empty a database that is not this repo's own" do
    allow(ActiveRecord::Base.connection).to receive(:current_database).and_return("someone_elses_app")
    add_member

    expect { empty_library }.to raise_error(/someone_elses_app/)
    expect(Member.count).to eq(1)
  end

  it "ignores DATABASE_URL, which may point at another app" do
    other = "postgres://nobody:nothing@localhost:1/someone_elses_app"
    shell = { "DATABASE_URL" => other, "PRIMARY_DATABASE_URL" => other }
    command = ["bin/rails", "runner", "puts ActiveRecord::Base.connection_db_config.database"]
    output, = Open3.capture2e(shell, *command, chdir: Rails.root.to_s)

    expect(output.strip).to eq("rails_engineering_patterns_test")
  end
end
