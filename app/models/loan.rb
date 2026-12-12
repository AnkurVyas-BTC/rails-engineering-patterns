# frozen_string_literal: true

class Loan < ApplicationRecord
  belongs_to :member
  belongs_to :copy
  has_many :notices, dependent: :destroy

  scope :open, -> { where(returned_at: nil) }
  scope :overdue, -> { open.where(due_on: ...Date.current) }

  def open? = returned_at.nil?
  def overdue? = open? && due_on.past?
end
