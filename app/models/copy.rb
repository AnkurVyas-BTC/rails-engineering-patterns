# frozen_string_literal: true

class Copy < ApplicationRecord
  belongs_to :book
  has_many :loans, dependent: :restrict_with_error

  scope :available, -> { where(on_loan: false) }
end
