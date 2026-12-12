# frozen_string_literal: true

require_relative "boot"

require "csv"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module RailsEngineeringPatterns
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: [])
    config.api_only = true
  end
end
