# frozen_string_literal: true

require "test_helper"

class AtOnceTest < ActiveSupport::TestCase
  test "gives back each thread's result in order" do
    assert_equal([0, 2, 4], Proofs::AtOnce.run(3) { |i| i * 2 })
  end

  test "gives back an error it was told to expect, and raises any other" do
    assert_equal([KeyError, KeyError], Proofs::AtOnce.run(2, expect: KeyError) { raise KeyError }.map(&:class))
    assert_raises(IOError) { Proofs::AtOnce.run(2, expect: KeyError) { raise IOError } }
  end
end
