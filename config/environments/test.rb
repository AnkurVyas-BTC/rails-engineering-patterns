# frozen_string_literal: true

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = ENV["CI"].present?
  config.consider_all_requests_local = true
  config.cache_store = :null_store
  config.action_dispatch.show_exceptions = :rescuable
  config.action_mailer.delivery_method = :test
  config.active_support.deprecation = :raise

  # Rails caches queries during each test, as it does during a request. Some
  # tests here count queries, and that would hide the repeated ones.
  config.active_support.executor_around_test_case = false
end
