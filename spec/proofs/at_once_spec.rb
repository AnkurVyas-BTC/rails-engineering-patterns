# frozen_string_literal: true

RSpec.describe Proofs::AtOnce do
  it "gives back each thread's result in order" do
    expect(described_class.run(3) { |i| i * 2 }).to eq([0, 2, 4])
  end

  it "gives back an error it was told to expect, and raises any other" do
    expect(described_class.run(2, expect: KeyError) { raise KeyError }).to all(be_a(KeyError))
    expect { described_class.run(2, expect: KeyError) { raise IOError } }.to raise_error(IOError)
  end
end
