# frozen_string_literal: true

class Member < ApplicationRecord
  has_many :loans, dependent: :restrict_with_error

  validates :name, presence: true
end
