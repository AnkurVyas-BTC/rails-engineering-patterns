# frozen_string_literal: true

ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.

# The proofs and tests empty every table. If your shell has a DATABASE_URL for
# another app, Rails would use that database, so forget it here.
ENV.delete("DATABASE_URL")
ENV.delete("PRIMARY_DATABASE_URL")
