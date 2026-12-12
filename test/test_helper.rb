# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "rails/test_help"
require "minitest/mock"
require "support/query_helpers"

module ActiveSupport
  class TestCase
    include ActiveJob::TestHelper
    include Proofs::SampleData
    include QueryHelpers

    # Each worker gets a database of its own. Up to 20 threads need a connection
    # in one test, and Postgres allows 100 in total.
    parallelize(workers: [4, Etc.nprocessors].min)

    # Many tests use several threads, each with its own connection. They cannot
    # see data inside another thread's transaction, so empty the tables instead.
    self.use_transactional_tests = false
    setup { empty_library }
    teardown { ActionMailer::Base.deliveries.clear }
  end
end
