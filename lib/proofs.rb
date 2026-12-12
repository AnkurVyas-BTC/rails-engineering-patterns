# frozen_string_literal: true

# Runs the common way and this repo's way against a real database, so each
# pattern's claim is something you can check. The common versions live here,
# not in app/, so nobody copies one by mistake.
module Proofs
  ALL = [LoanLimit, LastCopies, JobRunsTwice, JobForNothing, QueriesInALoop, DeepPage, CacheStampede, BulkImport].freeze
end
