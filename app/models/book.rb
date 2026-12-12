# frozen_string_literal: true

class Book < ApplicationRecord
  belongs_to :author
  has_many :copies, dependent: :restrict_with_error

  validates :title, :isbn, presence: true
end
