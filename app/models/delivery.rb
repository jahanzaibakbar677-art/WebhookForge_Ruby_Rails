class Delivery < ApplicationRecord
  belongs_to :event
  belongs_to :endpoint

  enum status: { pending: 0, processing: 1, succeeded: 2, failed: 3, abandoned: 4 }

  validates :attempt_count, numericality: { greater_than_or_equal_to: 0 }

  scope :recent_first, -> { order(created_at: :desc) }

  def terminal?
    succeeded? || abandoned?
  end
end
