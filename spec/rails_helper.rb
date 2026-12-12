# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "rspec/rails"

Rails.root.glob("spec/support/**/*.rb").each { |file| require file }
ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.include ActiveJob::TestHelper
  config.include ActiveSupport::Testing::TimeHelpers
  config.include Proofs::SampleData
  config.include QueryHelpers

  # Many specs use several threads, each with its own connection. They cannot
  # see data inside another thread's transaction, so empty the tables instead.
  config.use_transactional_fixtures = false
  config.before { empty_library }
  config.after { ActionMailer::Base.deliveries.clear }

  config.disable_monkey_patching!
  config.order = :random
end
